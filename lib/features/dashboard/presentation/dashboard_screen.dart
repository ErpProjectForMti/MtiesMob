import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/help/field_guide_screen.dart';
import '../../auth/presentation/security_settings_dialog.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../auth/data/user_model.dart';
import '../../profile/presentation/my_profile_screen.dart';
import '../../profile/presentation/people_directory_screen.dart';
import '../data/engineer_stats_model.dart';
import '../../ai_assistant/services/ai_access_manager.dart';
import '../../home/presentation/main_navigation_screen.dart';
import '../logic/dashboard_cubit.dart';
import '../../tickets/logic/tickets_cubit.dart';
import '../../search/presentation/global_search_screen.dart';
import '../../sync/data/offline_sync_service.dart';
import '../../sync/presentation/sync_center_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  const DashboardScreen({super.key, this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardCubit>().loadStats();
  }

  void _switchTab(int index) {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    } else {
      MainNavigationScreen.onSwitchTab?.call(index);
    }
  }

  String _getArabicRoleTitle(String? role) {
    switch (role?.toLowerCase()) {
      case 'engineer':
      case 'siteengineer':
        return 'مهندس موقع';
      case 'projectmanager':
        return 'مدير مشروع';
      case 'systemadmin':
      case 'admin':
        return 'إدارة النظام';
      case 'technicaloffice':
        return 'المكتب الفني';
      case 'procurement':
        return 'المشتريات';
      case 'accountant':
      case 'accounting':
        return 'الشؤون المالية';
      case 'customer':
        return 'بوابة العميل';
      default:
        return role ?? 'مهندس موقع';
    }
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.logout_rounded,
                  color: AppColors.rose,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  'تسجيل الخروج',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            content: Text(
              'هل أنت متأكد من رغبتك في تسجيل الخروج من منظومة MTI؟',
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: const Color(0xFF475569),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: Color(0xFF64748B)),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.rose,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  context.read<AuthCubit>().logout();
                },
                child: Text(
                  'تأكيد الخروج',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    final signalR = SignalRService();

    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withValues(alpha: 0.72),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 16,
        title: InkWell(
          onTap:
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyProfileScreen()),
              ),
          borderRadius: BorderRadius.circular(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'مرحباً، ${user?.fullName ?? "مهندس MTI"}',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreamBuilder<bool>(
                    stream: signalR.onConnectionStateChanged,
                    initialData: signalR.isConnected,
                    builder: (context, snapshot) {
                      final isOnline = snapshot.data ?? false;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isOnline ? AppColors.emerald : Colors.grey,
                              shape: BoxShape.circle,
                              boxShadow:
                                  isOnline
                                      ? [
                                        BoxShadow(
                                          color: AppColors.emerald.withValues(
                                            alpha: 0.6,
                                          ),
                                          blurRadius: 4,
                                        ),
                                      ]
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isOnline ? 'متصل' : 'اتصال...',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color:
                                  isOnline
                                      ? AppColors.emerald
                                      : AppColors.textMuted,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.royalBlue50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.royalBlue.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _getArabicRoleTitle(user?.roles.firstOrNull),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 9.5,
                          color: AppColors.royalBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: OfflineSyncService().pendingCountNotifier,
            builder: (context, pendingCount, _) {
              if (pendingCount == 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(
                    Icons.cloud_upload_outlined,
                    size: 14,
                    color: AppColors.secondary,
                  ),
                  label: Text(
                    '$pendingCount',
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.secondary,
                    ),
                  ),
                  backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
                  side: BorderSide(
                    color: AppColors.secondary.withValues(alpha: 0.3),
                  ),
                  onPressed:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SyncCenterScreen(),
                        ),
                      ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'البحث الشامل',
            icon: const Icon(Icons.search_rounded),
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
                ),
          ),
          IconButton(
            tooltip: 'مركز الإشعارات',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => _switchTab(12),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: Color(0xFF0F172A),
            ),
            tooltip: 'خيارات الحساب والأمان',
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            onSelected: (value) {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyProfileScreen()),
                );
              } else if (value == 'people') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PeopleDirectoryScreen(),
                  ),
                );
              } else if (value == 'security') {
                if (user != null) {
                  SecuritySettingsDialog.show(context, user);
                }
              } else if (value == 'help') {
                FieldGuideScreen.showAsModal(context);
              } else if (value == 'sync') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SyncCenterScreen()),
                );
              } else if (value == 'logout') {
                _confirmLogout(context);
              }
            },
            itemBuilder:
                (ctx) => [
                  PopupMenuItem(
                    value: 'profile',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_circle_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'ملفي المهني والشخصي',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'people',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.people_alt_outlined,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'دليل الزملاء وفريق العمل',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'security',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.fingerprint_rounded,
                          color: AppColors.emerald,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'أمان الحساب والبصمة',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'help',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'دليل الاستخدام والتشغيل',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'sync',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_sync_outlined,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'مركز المزامنة السحابية',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(height: 1),
                  PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          color: AppColors.rose,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'تسجيل الخروج',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.rose,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: CorporateGlassBackground(
        child: RefreshIndicator(
        onRefresh: () => context.read<DashboardCubit>().loadStats(),
        color: AppColors.primary,
        backgroundColor: Colors.transparent,
        child: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) {
            if (state is DashboardLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (state is DashboardError) {
              return LayoutBuilder(
                builder:
                    (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.cloud_off_rounded,
                                  size: 54,
                                  color: AppColors.rose,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  state.message,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed:
                                      () =>
                                          context
                                              .read<DashboardCubit>()
                                              .loadStats(),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    'إعادة المحاولة',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
              );
            }

            if (state is DashboardLoaded) {
              final stats = state.stats;

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (user != null && user.isEngineer)
                      _buildEngineerMyDayCard(user, stats),
                    // Quick Action Hero Banner with Official MTI Backdrop & Golden Glass Aesthetics
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Image.asset(
                              AppAssets.buildingExterior,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF0F172A).withValues(alpha: 0.90),
                                    const Color(0xFF1E293B).withValues(alpha: 0.85),
                                    const Color(0xFF78350F).withValues(alpha: 0.70), // Warm Golden Amber Glow
                                  ],
                                  stops: const [0.0, 0.60, 1.0],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                          ),
                          // Golden Top Glass Sheen
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFFF59E0B).withValues(alpha: 0.18),
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.20),
                                  ],
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFF59E0B).withValues(alpha: 0.55),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                                  blurRadius: 22,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFEF3C7),
                                            Color(0xFFFDE68A),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFF59E0B),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.engineering_rounded,
                                        color: Color(0xFFB45309),
                                        size: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B).withValues(alpha: 0.20),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(
                                                color: const Color(0xFFF59E0B).withValues(alpha: 0.55),
                                                width: 1,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.stars_rounded,
                                                  color: Color(0xFFFBBF24),
                                                  size: 13,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'منظومة MTI الهندسية',
                                                  style: GoogleFonts.cairo(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: const Color(0xFFFDE68A),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            'منظومة المشروعات والعمليات الميدانية',
                                            style: GoogleFonts.cairo(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                              height: 1.25,
                                            ),
                                            maxLines: 2,
                                            softWrap: true,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'سجل تقارير اليوم، التكليفات، وبلاغات الأنظمة الأمنية',
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                              color: const Color(0xFFE2E8F0),
                                            ),
                                            maxLines: 2,
                                            softWrap: true,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFFBBF24),
                                              Color(0xFFD97706),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            foregroundColor: const Color(0xFF0F172A),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 11,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(
                                                12,
                                              ),
                                            ),
                                          ),
                                          onPressed:
                                              () => _switchTab(5), // Reports
                                          icon: const Icon(
                                            Icons.add_photo_alternate_rounded,
                                            size: 17,
                                            color: Color(0xFF0F172A),
                                          ),
                                          label: Text(
                                            'تقرير موقع يومي',
                                            style: GoogleFonts.cairo(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: Colors.white.withValues(alpha: 0.10),
                                          foregroundColor: Colors.white,
                                          side: BorderSide(
                                            color: const Color(0xFFF59E0B).withValues(alpha: 0.50),
                                            width: 1.2,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        onPressed:
                                            () => _switchTab(1), // Workspace
                                        icon: const Icon(
                                          Icons.timer_rounded,
                                          size: 17,
                                          color: Color(0xFFFBBF24),
                                        ),
                                        label: Text(
                                          'مساحة عملي',
                                          style: GoogleFonts.cairo(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                InkWell(
                                  onTap:
                                      () => _switchTab(
                                        17,
                                      ), // Attendance & Timesheets
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.28,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFF59E0B).withValues(
                                          alpha: 0.35,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.fingerprint_rounded,
                                          size: 18,
                                          color: Color(0xFFFBBF24),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'سجل الحضور والدوام الميداني (دورة 24/25 والكشف اليومي)',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.cairo(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFFFEF3C7),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 11,
                                          color: Color(0xFFFBBF24),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // MTI Intelligence AI Assistant Card
                    ValueListenableBuilder<bool>(
                      valueListenable: AiAccessManager.notifier,
                      builder: (context, isAiVisible, _) {
                        if (!isAiVisible) return const SizedBox.shrink();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () => _switchTab(19),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.royalBlue.withValues(alpha: 0.35),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.royalBlue.withValues(alpha: 0.10),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.2),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.psychology_rounded,
                                        color: AppColors.primary,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  'MTI Intelligence — المساعد الذكي',
                                                  style: GoogleFonts.cairo(
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.textPrimary,
                                                    fontSize: 13,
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
                                                  color: AppColors.primary.withValues(
                                                    alpha: 0.2,
                                                  ),
                                                  borderRadius: BorderRadius.circular(
                                                    6,
                                                  ),
                                                ),
                                                child: Text(
                                                  'جديد',
                                                  style: GoogleFonts.cairo(
                                                    color: AppColors.primary,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 9,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'تشخيص أعطال الأنظمة الأمنية والشبكات وحلول MTI المعتمدة',
                                            maxLines: 2,
                                            softWrap: true,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.cairo(
                                              color: const Color(0xFF475569),
                                              fontSize: 11,
                                              height: 1.25,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 13,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    ),

                    // Quick Shortcuts Row
                    Row(
                      children: [
                        BlocBuilder<TicketsCubit, TicketsState>(
                          builder: (context, tState) {
                            final count = tState is TicketsLoaded ? tState.unreadCount : 0;
                            return _buildQuickActionTile(
                              icon: Icons.confirmation_number_rounded,
                              label: 'بلاغات الأعطال',
                              color: AppColors.rose,
                              badgeCount: count,
                              onTap: () {
                                context.read<TicketsCubit>().markTicketsAsSeen();
                                _switchTab(16);
                              },
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildQuickActionTile(
                          icon: Icons.assignment_rounded,
                          label: 'متابعة المهام',
                          color: AppColors.secondary,
                          onTap: () => _switchTab(6), // Tasks
                        ),
                        const SizedBox(width: 8),
                        _buildQuickActionTile(
                          icon: Icons.layers_rounded,
                          label: 'اللوحات الهندسية',
                          color: AppColors.purple,
                          onTap: () => _switchTab(7), // Technical Office
                        ),
                        const SizedBox(width: 8),
                        _buildQuickActionTile(
                          icon: Icons.receipt_long_rounded,
                          label: 'مصروفات الموقع',
                          color: AppColors.emerald,
                          onTap: () => _switchTab(10), // Accounting
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Section: KPIs Title
                    Text(
                      'المؤشرات الهندسية الميدانية',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // KPI Grid
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.25,
                      children: [
                        _buildKpiCard(
                          title: 'المشروعات المخصصة',
                          count: stats.myProjectsCount,
                          icon: Icons.apartment_rounded,
                          color: AppColors.secondary,
                          onTap: () => _switchTab(3), // Projects
                        ),
                        _buildKpiCard(
                          title: 'المواقع الميدانية',
                          count: stats.mySitesCount,
                          icon: Icons.place_rounded,
                          color: AppColors.teal,
                          onTap: () => _switchTab(4), // Sites
                        ),
                        _buildKpiCard(
                          title: 'المهام قيد التنفيذ',
                          count: stats.pendingTasksCount,
                          icon: Icons.pending_actions_rounded,
                          color: AppColors.primary,
                          onTap: () => _switchTab(6), // Tasks
                        ),
                        _buildKpiCard(
                          title: 'مهام متأخرة',
                          count: stats.overdueTasksCount,
                          icon: Icons.warning_amber_rounded,
                          color: AppColors.rose,
                          isWarning: stats.overdueTasksCount > 0,
                          onTap: () => _switchTab(6), // Tasks
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Recent Messages Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'توجيهات ورسائل الشات الفوري',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _switchTab(11), // Chat
                          icon: const Icon(Icons.arrow_back_rounded, size: 14),
                          label: Text(
                            'فتح الشات',
                            style: GoogleFonts.cairo(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (stats.recentMessages.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Center(
                          child: Text(
                            'لا توجد رسائل جديدة حالياً',
                            style: GoogleFonts.cairo(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                    else
                      ...stats.recentMessages.map((msg) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.cardBorder),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.primary.withValues(
                                alpha: 0.15,
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              msg.senderName,
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              msg.preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: const Color(0xFF475569),
                              ),
                            ),
                            trailing: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 13,
                              color: Color(0xFF64748B),
                            ),
                            onTap: () => _switchTab(11),
                          ),
                        );
                      }),
                  ],
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
        ),
    ),
  );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    Widget iconWidget = Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 18),
    );

    if (badgeCount > 0) {
      iconWidget = Badge(
        label: Text(
          badgeCount > 99 ? '99+' : badgeCount.toString(),
          style: GoogleFonts.cairo(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.rose,
        offset: const Offset(4, -4),
        child: iconWidget,
      );
    }

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 78),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(height: 5),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 10.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    bool isWarning = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isWarning
              ? const Color(0xFFFFF1F2).withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isWarning
                ? const Color(0xFFFECDD3)
                : Colors.white.withValues(alpha: 0.9),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$count',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  title,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: isWarning ? color : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEngineerMyDayCard(UserModel? user, EngineerStatsModel stats) {
    final firstName = user?.fullName.split(' ').first ?? 'يا بشمهندس';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.wb_sunny_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'صباح الخير، $firstName ☀️',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      stats.siteName != null && stats.siteName!.trim().isNotEmpty ? 'موقع اليوم الميداني: ${stats.siteName}' : 'لا يوجد موقع مخصص حالياً',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: const Color(0xFF475569),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.emerald.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: 12,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '08:00 → ...',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.emerald,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMyDayMetricPill(
                label: 'المهام المطلوبة',
                value: '${stats.activeTasksCount}',
                color: AppColors.primary,
                icon: Icons.assignment_outlined,
                onTap: () => _switchTab(6),
              ),
              const SizedBox(width: 8),
              _buildMyDayMetricPill(
                label: 'التقارير اليومية',
                value: '${stats.dailyReportsCount}',
                color: AppColors.secondary,
                icon: Icons.description_outlined,
                onTap: () => _switchTab(5),
              ),
              const SizedBox(width: 8),
              _buildMyDayMetricPill(
                label: 'المشروعات المخصصة',
                value: '${stats.myProjectsCount}',
                color: AppColors.teal,
                icon: Icons.apartment_rounded,
                onTap: () => _switchTab(3),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.royalBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _switchTab(1),
              icon: const Icon(Icons.play_circle_fill_rounded, size: 20),
              label: Text(
                'بدء العمل الميداني الآن (Start Work)',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyDayMetricPill({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.70),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
          ),
          child: Column(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(
                  fontSize: 10,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
