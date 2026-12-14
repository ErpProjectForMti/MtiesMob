import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/storage/storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/corporate_glass_background.dart';
import '../../../core/widgets/mti_ui_kit.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/help/field_guide_screen.dart';
import '../../auth/presentation/security_settings_dialog.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../auth/data/user_model.dart';
import '../../profile/logic/profile_cubit.dart';
import '../../profile/logic/profile_state.dart';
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
      case 'generalmanager':
      case 'systemadmin':
      case 'admin':
        return 'المدير العام';
      case 'projectmanager':
        return 'مدير مشروع';
      case 'engineer':
      case 'siteengineer':
        return 'مهندس موقع';
      case 'softwareengineer':
        return 'مهندس برمجيات';
      case 'technicaloffice':
        return 'المكتب الفني';
      case 'maintenance':
        return 'الصيانة';
      case 'accountant':
      case 'accounting':
        return 'المحاسبة';
      case 'customer':
      case 'customeradmin':
      case 'customermember':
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
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: AppColors.cardBorder, width: 1.5),
            ),
            title: Row(
              children: [
                Icon(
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
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            content: Text(
              'هل أنت متأكد من رغبتك في تسجيل الخروج من منظومة MTI؟',
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.textSecondary),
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
      data: AppTheme.currentTheme,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 68,
          titleSpacing: 18,
          title: InkWell(
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyProfileScreen()),
                ),
            borderRadius: BorderRadius.circular(14),
            child: Row(
              children: [
                BlocBuilder<ProfileCubit, ProfileState>(
                  builder: (context, profileState) {
                    final loadedPic =
                        profileState is ProfileLoaded
                            ? profileState.profile.profilePictureUrl
                            : null;
                    final avatarUrl =
                        (loadedPic != null && loadedPic.isNotEmpty)
                            ? loadedPic
                            : (user?.avatarUrl ?? '');

                    Widget fallbackInitial() => Center(
                      child: Text(
                        (user?.fullName.trim().isNotEmpty ?? false)
                            ? user!.fullName.trim()[0].toUpperCase()
                            : 'M',
                        style: GoogleFonts.cairo(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    );

                    return Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.cardBorder,
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x281F4FD8),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child:
                            avatarUrl.isNotEmpty
                                ? CachedNetworkImage(
                                  imageUrl: avatarUrl,
                                  httpHeaders: StorageService.authHeaders,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => fallbackInitial(),
                                  errorWidget: (_, __, ___) => fallbackInitial(),
                                )
                                : fallbackInitial(),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _getArabicRoleTitle(user?.roles.firstOrNull),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      Text(
                        () {
                          final raw = (user?.fullName ?? '').trim();
                          final firstName =
                              raw.isEmpty
                                  ? 'مهندس MTI'
                                  : raw.split(RegExp(r'\s+')).first;
                          return 'مرحباً، $firstName';
                        }(),
                        style: GoogleFonts.cairo(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.25,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            StreamBuilder<bool>(
              stream: signalR.onConnectionStateChanged,
              initialData: signalR.isConnected,
              builder: (context, snapshot) {
                final isOnline = snapshot.data ?? false;
                if (isOnline) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.roseSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'غير متصل',
                            style: GoogleFonts.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<int>(
              valueListenable: OfflineSyncService().pendingCountNotifier,
              builder: (context, pendingCount, _) {
                if (pendingCount == 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Center(
                    child: MtiHeaderIconButton(
                      icon: Icons.cloud_upload_outlined,
                      tooltip: 'مزامنة ($pendingCount)',
                      iconColor: AppColors.primaryText,
                      onPressed:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SyncCenterScreen(),
                            ),
                          ),
                    ),
                  ),
                );
              },
            ),
            Center(
              child: MtiHeaderIconButton(
                icon: Icons.notifications_outlined,
                tooltip: 'مركز الإشعارات',
                onPressed: () => _switchTab(12),
              ),
            ),
            const SizedBox(width: 6),
            PopupMenuButton<String>(
              icon: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder, width: 1),
                ),
                child: Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textPrimary,
                  size: 21,
                ),
              ),
              padding: EdgeInsets.zero,
              tooltip: 'خيارات الحساب والأمان',
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: AppColors.cardBorder),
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
                        Icon(
                          Icons.account_circle_outlined,
                          color: AppColors.primaryText,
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
                        Icon(
                          Icons.people_alt_outlined,
                          color: AppColors.primaryText,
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
                        Icon(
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
                        Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.primaryText,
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
                        Icon(
                          Icons.cloud_sync_outlined,
                          color: AppColors.primaryText,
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
                        Icon(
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
              return ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  MtiSkeletonCard(height: 150),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: MtiSkeletonCard(height: 82)),
                      SizedBox(width: 8),
                      Expanded(child: MtiSkeletonCard(height: 82)),
                      SizedBox(width: 8),
                      Expanded(child: MtiSkeletonCard(height: 82)),
                    ],
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: MtiSkeletonCard(height: 112)),
                      SizedBox(width: 10),
                      Expanded(child: MtiSkeletonCard(height: 112)),
                    ],
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: MtiSkeletonCard(height: 112)),
                      SizedBox(width: 10),
                      Expanded(child: MtiSkeletonCard(height: 112)),
                    ],
                  ),
                ],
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
                        child: MtiErrorState(
                          message: state.message,
                          onRetry:
                              () =>
                                  context.read<DashboardCubit>().loadStats(),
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
                    // Capsule Search Bar (NewMockup 4.1 #2)
                    MtiCard(
                      radius: 999,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      margin: const EdgeInsets.only(bottom: 14),
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GlobalSearchScreen(),
                            ),
                          ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ابحث في المشروعات والمهام...',
                              style: GoogleFonts.cairo(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Quick Action Hero Banner with Official MTI Backdrop & Golden Glass Aesthetics
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Image.asset(
                              AppAssets.buildingExterior,
                              fit: BoxFit.cover,
                              cacheWidth: 900,
                            ),
                          ),
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF0F172A).withValues(alpha: 0.90),
                                    const Color(0xFF1E293B).withValues(alpha: 0.85),
                                    const Color(0xFF78350F).withValues(alpha: 0.70),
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
                                              color: const Color(0xFFF59E0B)
                                                  .withValues(alpha: 0.20),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: const Color(0xFFF59E0B)
                                                    .withValues(alpha: 0.55),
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
                                                    color: const Color(
                                                      0xFFFDE68A,
                                                    ),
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
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            foregroundColor: const Color(
                                              0xFF0F172A,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 11,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          onPressed: () => _switchTab(5),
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
                                          backgroundColor: Colors.white
                                              .withValues(alpha: 0.10),
                                          foregroundColor: Colors.white,
                                          side: BorderSide(
                                            color: const Color(0xFFF59E0B)
                                                .withValues(alpha: 0.50),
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
                                        onPressed: () => _switchTab(1),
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
                                  onTap: () => _switchTab(17),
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
                                        color: const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.35),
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
                    const SizedBox(height: 14),

                    // MTI Intelligence AI Card with 5px Red Right Accent Bar (NewMockup 4.1 #4)
                    ValueListenableBuilder<bool>(
                      valueListenable: AiAccessManager.notifier,
                      builder: (context, isAiVisible, _) {
                        if (!isAiVisible) return const SizedBox.shrink();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.cardBorder,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.cardEdge,
                                    blurRadius: 0,
                                    offset: Offset(0, 2),
                                  ),
                                  BoxShadow(
                                    color: Color(0x14101828),
                                    blurRadius: 22,
                                    offset: Offset(0, 10),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => _switchTab(19),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Container(
                                        width: 5,
                                        color: AppColors.accent,
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 14,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'MTI Intelligence',
                                                      style: GoogleFonts.cairo(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            AppColors
                                                                .textPrimary,
                                                        fontSize: 15,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      'تشخيص أعطال الأنظمة والشبكات وحلول MTI',
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: GoogleFonts.cairo(
                                                        color:
                                                            AppColors
                                                                .textSecondary,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'اسأل ←',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.accentDark,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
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
                    const MtiSectionHeader(title: 'المؤشرات الهندسية الميدانية'),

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
                          color: AppColors.primary,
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
                          color: AppColors.amber,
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
                    const SizedBox(height: 20),

                    // Recent Messages Section
                    MtiSectionHeader(
                      title: 'توجيهات ورسائل الشات الفوري',
                      actionLabel: 'فتح الشات',
                      onAction: () => _switchTab(11),
                    ),

                    if (stats.recentMessages.isEmpty)
                      MtiCard(
                        padding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 14,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'لا توجد رسائل جديدة حالياً',
                              style: GoogleFonts.cairo(
                                color: AppColors.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...stats.recentMessages.map((msg) {
                        return MtiCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          onTap: () => _switchTab(11),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.person_rounded,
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
                                      msg.senderName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      msg.preview,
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
                              Icon(
                                Icons.chevron_left_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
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
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder, width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardEdge,
                blurRadius: 0,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x14101828),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 74),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(height: 6),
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
                    color: AppColors.textPrimary,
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isWarning ? AppColors.roseSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isWarning ? AppColors.accent : AppColors.cardBorder,
            width: isWarning ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardEdge,
              blurRadius: 0,
              offset: Offset(0, 2),
            ),
            BoxShadow(
              color: Color(0x14101828),
              blurRadius: 22,
              offset: Offset(0, 10),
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
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                Text(
                  '$count',
                  style: GoogleFonts.outfit(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: isWarning ? color : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
                    fontWeight: FontWeight.w700,
                    color: isWarning ? color : AppColors.textSecondary,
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
    return MtiCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.wb_sunny_outlined,
                  color: AppColors.primaryText,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحباً، $firstName',
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      stats.siteName != null && stats.siteName!.trim().isNotEmpty
                          ? 'موقع اليوم الميداني: ${stats.siteName}'
                          : 'لا يوجد موقع مخصص حالياً',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              MtiStatusBadge(
                label: '08:00',
                color: AppColors.emerald,
                icon: Icons.timer_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: AppColors.cardBorder),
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
                color: AppColors.emerald,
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
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _switchTab(1),
              icon: const Icon(Icons.play_circle_fill_rounded, size: 20),
              label: Text(
                'بدء العمل الميداني الآن',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w800,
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
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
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
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
