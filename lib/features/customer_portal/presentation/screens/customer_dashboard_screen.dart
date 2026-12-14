import '../../../profile/presentation/my_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/storage/storage_service.dart';
import '../../../auth/logic/auth_cubit.dart';
import '../../data/customer_portal_models.dart';

class CustomerDashboardScreen extends StatelessWidget {
  final CustomerDashboardModel? dashboard;
  final VoidCallback onRefresh;
  final Function(int) onNavigateTab;

  const CustomerDashboardScreen({
    super.key,
    required this.dashboard,
    required this.onRefresh,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final projects = dashboard?.myProjects ?? [];
    final sites = dashboard?.mySites ?? [];
    final openTickets = dashboard?.openTickets ?? [];
    final recentDocs = dashboard?.recentDocuments ?? [];
    final user = context.watch<AuthCubit>().currentUser;
    final userName =
        user?.fullName.trim().isNotEmpty == true
            ? user!.fullName
            : 'العميل الكريم';
    final userJob =
        (user?.jobTitle?.trim().isNotEmpty == true)
            ? user!.jobTitle!.trim()
            : 'عميل معتمد';
    final avatarUrl = user?.avatarUrl ?? '';

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Welcome Header with Avatar & Job Title
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardEdge,
                  blurRadius: 0,
                  offset: Offset(0, 2),
                ),
                BoxShadow(
                  color: Color(0x10101828),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyProfileScreen(),
                      ),
                    );
                  },
                  child: Container(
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
                          avatarUrl.isNotEmpty
                              ? CachedNetworkImage(
                                imageUrl: avatarUrl,
                                httpHeaders: StorageService.authHeaders,
                                fit: BoxFit.cover,
                                placeholder:
                                    (_, __) => Container(
                                      color: AppColors.royalBlue.withValues(
                                        alpha: 0.1,
                                      ),
                                      child: const Center(
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.royalBlue,
                                          ),
                                        ),
                                      ),
                                    ),
                                errorWidget:
                                    (_, __, ___) =>
                                        _buildAvatarFallback(userName),
                              )
                              : _buildAvatarFallback(userName),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'مرحباً، $userName',
                              style: GoogleFonts.cairo(
                                fontSize: 16,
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
                              color: AppColors.emerald.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              userJob,
                              style: GoogleFonts.cairo(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.emerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'متابعة حية ومباشرة لنسب إنجاز مشاريعك والمستندات والتذاكر',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'تعديل الملف الشخصي والصورة',
                  icon: const Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.royalBlue,
                    size: 24,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyProfileScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // KPI Cards
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  'المشاريع النشطة',
                  '${projects.length}',
                  Icons.apartment_rounded,
                  AppColors.primary,
                  () => onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildKpiCard(
                  'المواقع الميدانية',
                  '${sites.length}',
                  Icons.pin_drop_rounded,
                  AppColors.teal,
                  () => onNavigateTab(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  'المستندات المنشورة',
                  '${recentDocs.length}',
                  Icons.description_rounded,
                  AppColors.secondary,
                  () => onNavigateTab(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildKpiCard(
                  'تذاكر الدعم المفتوحة',
                  '${openTickets.length}',
                  Icons.support_agent_rounded,
                  AppColors.rose,
                  () => onNavigateTab(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Projects Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'مشاريعك الإنشائية (${projects.length}):',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () => onNavigateTab(1),
                child: Text(
                  'عرض الكل',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (projects.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Center(
                child: Text(
                  'لا توجد مشاريع مسندة لحسابك حالياً',
                  style: GoogleFonts.cairo(color: AppColors.textMuted),
                ),
              ),
            )
          else
            ...projects
                .take(3)
                .map(
                  (p) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.royalBlue.withValues(
                          alpha: 0.12,
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.royalBlue,
                        ),
                      ),
                      title: Text(
                        p.name,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        'كود: ${p.code ?? "N/A"} • عدد المواقع: ${p.sitesCount}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          p.status ?? 'قيد التنفيذ',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.emerald,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

          const SizedBox(height: 16),

          // Recent Documents Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'أحدث المستندات والمخططات المنشورة لك:',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () => onNavigateTab(2),
                child: Text(
                  'المستندات',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (recentDocs.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Center(
                child: Text(
                  'لم يتم نشر مستندات أو تقارير تسليم لحسابك بعد',
                  style: GoogleFonts.cairo(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            ...recentDocs
                .take(3)
                .map(
                  (doc) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.emerald.withValues(
                          alpha: 0.12,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          color: AppColors.emerald,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        doc.title,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        'المشروع: ${doc.projectName ?? "عام"} • التاريخ: ${DateHelper.formatArabic(doc.createdAt)}',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppColors.royalBlue,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(
    String title,
    String count,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 22),
                Text(
                  count,
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: const Color(0xFF334155),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarFallback(String name) {
    final initial = name.trim().isNotEmpty ? name.trim().characters.first : 'ع';
    return Container(
      color: AppColors.royalBlue.withValues(alpha: 0.12),
      child: Center(
        child: Text(
          initial,
          style: GoogleFonts.cairo(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.royalBlue,
          ),
        ),
      ),
    );
  }
}
