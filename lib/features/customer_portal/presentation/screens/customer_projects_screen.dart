import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/customer_portal_models.dart';

class CustomerProjectsScreen extends StatelessWidget {
  final List<CustomerProjectModel> projects;
  final List<CustomerSiteModel> sites;
  final VoidCallback onRefresh;

  const CustomerProjectsScreen({
    super.key,
    required this.projects,
    required this.sites,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'المشاريع والمواقع الميدانية المصرح لك بمتابعتها (${projects.length}):',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),

          if (projects.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Text(
                  'لا توجد مشاريع مخصصة لحسابك حالياً',
                  style: GoogleFonts.cairo(color: AppColors.textMuted),
                ),
              ),
            )
          else
            ...projects.map((p) {
              final projectSites =
                  sites.where((s) => s.projectId == p.id).toList();

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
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
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              p.name,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.royalBlue.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              p.code ?? 'MTI-PRJ',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.royalBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (p.description != null &&
                          p.description!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          p.description!,
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                      Divider(
                        height: 20,
                        color: Colors.grey.withValues(alpha: 0.2),
                      ),

                      Row(
                        children: [
                          const Icon(
                            Icons.pin_drop_rounded,
                            size: 14,
                            color: AppColors.teal,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'المواقع المسجلة للمشروع: ${projectSites.length}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.teal,
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.support_agent_rounded,
                            size: 14,
                            color: AppColors.rose,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'التذاكر المفتوحة: ${p.openTicketsCount}',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),

                      if (projectSites.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ...projectSites.map(
                          (s) => Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: AppColors.royalBlue,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      if (s.address != null)
                                        Text(
                                          s.address!,
                                          style: GoogleFonts.cairo(
                                            fontSize: 10,
                                            color: const Color(0xFF64748B),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                                if (s.primaryEngineerName != null)
                                  Text(
                                    'م/ ${s.primaryEngineerName}',
                                    style: GoogleFonts.cairo(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.royalBlue,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
