import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/signalr_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../accounting/presentation/accounting_screen.dart';
import '../../administration/presentation/administration_screen.dart';
import '../../analytics/presentation/analytics_reports_screen.dart';
import '../../approvals/presentation/approvals_center_screen.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../chat/logic/chat_cubit.dart';
import '../../chat/presentation/conversations_screen.dart';
import '../../daily_reports/presentation/daily_reports_screen.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../documents/presentation/documents_screen.dart';
import '../../materials/presentation/materials_assets_screen.dart';
import '../../notifications/logic/notifications_cubit.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../organization/presentation/organization_screen.dart';
import '../../projects/presentation/projects_screen.dart';
import '../../sites/presentation/sites_operations_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';
import '../../technical_office/presentation/technical_office_screen.dart';
import '../../workspace/presentation/my_workspace_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  static void Function(int tabIndex)? onSwitchTab;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  bool _isSidebarCollapsed = false;
  bool _isSignalRConnected = false;
  StreamSubscription? _signalRSub;

  @override
  void initState() {
    super.initState();
    _isSignalRConnected = SignalRService().isConnected;
    _signalRSub = SignalRService().onConnectionStateChanged.listen((connected) {
      if (mounted) setState(() => _isSignalRConnected = connected);
    });

    MainNavigationScreen.onSwitchTab = (idx) {
      if (mounted) {
        _onSelectTab(_resolveTabIndex(idx));
      }
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().checkPendingNotification();
      context.read<NotificationsCubit>().loadNotifications();
      context.read<ChatCubit>().loadConversations();
    });
  }

  @override
  void dispose() {
    _signalRSub?.cancel();
    if (MainNavigationScreen.onSwitchTab != null) {
      MainNavigationScreen.onSwitchTab = null;
    }
    super.dispose();
  }

  int _resolveTabIndex(int index) {
    switch (index) {
      case 1:
        return 3; // Projects
      case 2:
        return 6; // Tasks
      case 3:
        return 5; // Reports
      case 4:
        return 11; // Chat
      case 5:
        return 8; // Documents
      case 6:
        return 12; // Notifications
      default:
        return index.clamp(0, 15);
    }
  }

  void _onSelectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _showAllModulesModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.grid_view_rounded, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        'جميع أقسام ووحدات المنظومة (16 وحدة)',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: GridView.builder(
                      controller: scrollController,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: _navigationItems.length,
                      itemBuilder: (context, idx) {
                        final item = _navigationItems[idx];
                        final isSelected = _currentIndex == idx;
                        return InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            _onSelectTab(idx);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary.withValues(alpha: 0.15)
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                              ),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  item.icon,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                  size: 26,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: Text(
          'تسجيل الخروج',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من رغبتك في تسجيل الخروج من منظومة MTI؟',
          style: GoogleFonts.cairo(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.rose,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthCubit>().logout();
            },
            child: Text('تسجيل الخروج', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  List<_NavItem> get _navigationItems => [
        _NavItem(0, 'الرئيسية (Dashboard)', Icons.dashboard_rounded, 'لوحات القيادة'),
        _NavItem(1, 'مساحة عملي الشخصية', Icons.person_pin_circle_rounded, 'لوحات القيادة'),
        _NavItem(2, 'مركز الاعتمادات', Icons.rate_review_rounded, 'لوحات القيادة'),
        _NavItem(3, 'المشاريع والمعالم', Icons.apartment_rounded, 'المشاريع والميدان'),
        _NavItem(4, 'المواقع والعمليات', Icons.location_city_rounded, 'المشاريع والميدان'),
        _NavItem(5, 'التقارير اليومية', Icons.post_add_rounded, 'المشاريع والميدان'),
        _NavItem(6, 'مركز المهام', Icons.assignment_rounded, 'المشاريع والميدان'),
        _NavItem(7, 'المكتب الفني والـ CAD', Icons.architecture_rounded, 'المكتب الفني والوثائق'),
        _NavItem(8, 'المستندات السحابية', Icons.folder_special_rounded, 'المكتب الفني والوثائق'),
        _NavItem(9, 'المواد والمستودعات', Icons.warehouse_rounded, 'المكتب الفني والوثائق'),
        _NavItem(10, 'الإدارة المالية والمستخلصات', Icons.account_balance_rounded, 'المكتب الفني والوثائق'),
        _NavItem(11, 'المحادثات والشات', Icons.chat_bubble_rounded, 'التواصل والإدارة'),
        _NavItem(12, 'مركز الإشعارات', Icons.notifications_active_rounded, 'التواصل والإدارة'),
        _NavItem(13, 'الهيكل التنظيمي و RACI', Icons.corporate_fare_rounded, 'التواصل والإدارة'),
        _NavItem(14, 'إدارة النظام والرقابة', Icons.admin_panel_settings_rounded, 'التواصل والإدارة'),
        _NavItem(15, 'التقارير والتحليلات', Icons.analytics_rounded, 'التواصل والإدارة'),
      ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    final isWide = MediaQuery.of(context).size.width >= 850;

    final screens = [
      DashboardScreen(onNavigateTab: (tabIndex) {
        // Map dashboard quick actions:
        // 0: Projects (3), 1: Tasks (6), 2: Reports (5), 3: Chat (11), 4: Notifications (12)
        final targetIndex = tabIndex == 0
            ? 3
            : tabIndex == 1
                ? 6
                : tabIndex == 2
                    ? 5
                    : tabIndex == 3
                        ? 11
                        : 12;
        _onSelectTab(targetIndex);
      }),
      const MyWorkspaceScreen(),
      const ApprovalsCenterScreen(),
      const ProjectsScreen(),
      const SitesOperationsScreen(),
      const DailyReportsScreen(),
      const TasksScreen(),
      const TechnicalOfficeScreen(),
      const DocumentsScreen(),
      const MaterialsAssetsScreen(),
      const AccountingScreen(),
      const ConversationsScreen(),
      const NotificationsScreen(),
      const OrganizationScreen(),
      const AdministrationScreen(),
      const AnalyticsReportsScreen(),
    ];

    if (isWide) {
      return Scaffold(
        body: Column(
          children: [
            // Enterprise Topbar
            _buildEnterpriseTopbar(user),
            const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

            // Main Content Area with Sidebar
            Expanded(
              child: Row(
                children: [
                  _buildEnterpriseSidebar(),
                  const VerticalDivider(thickness: 1, width: 1, color: AppColors.cardBorder),
                  Expanded(
                    child: IndexedStack(
                      index: _currentIndex,
                      children: screens,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile / Narrow Layout
    final mobileBottomIndices = [0, 3, 6, 5, 11];
    final currentBottomBarIndex = mobileBottomIndices.indexOf(_currentIndex);

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.engineering_rounded, color: Colors.black87, size: 20),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MTI Enterprise Solutions',
              style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isSignalRConnected ? AppColors.emerald : AppColors.rose,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  _isSignalRConnected ? 'متصل لحظياً (SignalR)' : 'إعادة الاتصال...',
                  style: GoogleFonts.cairo(
                    fontSize: 9,
                    color: _isSignalRConnected ? AppColors.emerald : AppColors.rose,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'جميع أقسام ووحدات المنظومة',
            icon: const Icon(Icons.grid_view_rounded, color: AppColors.primary),
            onPressed: () => _showAllModulesModal(context),
          ),
          IconButton(
            tooltip: 'الإشعارات',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => _onSelectTab(12),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentBottomBarIndex == -1 ? 0 : currentBottomBarIndex,
        onTap: (navIdx) => _onSelectTab(mobileBottomIndices[navIdx]),
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        backgroundColor: AppColors.surface,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold),
        unselectedLabelStyle: GoogleFonts.cairo(fontSize: 10),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.apartment_outlined),
            activeIcon: Icon(Icons.apartment),
            label: 'المشاريع',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'المهام',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.post_add_outlined),
            activeIcon: Icon(Icons.post_add),
            label: 'التقارير',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'الشات',
          ),
        ],
      ),
    );
  }

  Widget _buildEnterpriseTopbar(dynamic user) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: AppColors.surface,
      child: Row(
        children: [
          // Logo & Branding
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.engineering_rounded, color: Colors.black87, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MTI Enterprise Solutions',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'منظومة إدارة المشاريع والمواقع الميدانية والمكتب الفني',
                style: GoogleFonts.cairo(fontSize: 10, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(width: 20),

          // SignalR Live Indicator Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (_isSignalRConnected ? AppColors.emerald : AppColors.rose)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: (_isSignalRConnected ? AppColors.emerald : AppColors.rose)
                    .withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isSignalRConnected ? AppColors.emerald : AppColors.rose,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _isSignalRConnected ? 'متصل لحظياً (Live SignalR)' : 'جاري الاتصال...',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _isSignalRConnected ? AppColors.emerald : AppColors.rose,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // External Portal Link
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            icon: const Icon(Icons.open_in_browser_rounded, size: 16),
            label: Text(
              'بوابة الويب المركزية',
              style: GoogleFonts.cairo(fontSize: 12),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'رابط بوابة الويب المركزية للشركة: ${ApiConstants.webPortalUrl}',
                    style: GoogleFonts.cairo(),
                  ),
                  backgroundColor: AppColors.card,
                ),
              );
            },
          ),
          const SizedBox(width: 12),

          // Direct Chat Icon
          IconButton(
            tooltip: 'المحادثات والشات الفوري',
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
            onPressed: () => _onSelectTab(11),
          ),

          // Notifications Icon
          IconButton(
            tooltip: 'مركز الإشعارات',
            icon: const Icon(Icons.notifications_outlined, size: 22),
            onPressed: () => _onSelectTab(12),
          ),
          const SizedBox(width: 14),

          // User Profile Card & Role Pill
          if (user != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        user.fullName,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        user.jobTitle ?? (user.roles.isNotEmpty ? user.roles.first : 'عضو الفريق'),
                        style: GoogleFonts.cairo(fontSize: 10, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],

          // Logout Button
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout_rounded, color: AppColors.rose, size: 20),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEnterpriseSidebar() {
    final width = _isSidebarCollapsed ? 76.0 : 260.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      color: AppColors.surface,
      child: Column(
        children: [
          // Sidebar Toggle Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisAlignment:
                  _isSidebarCollapsed ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
              children: [
                if (!_isSidebarCollapsed)
                  Text(
                    'وحدات المنظومة',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                  ),
                IconButton(
                  icon: Icon(
                    _isSidebarCollapsed ? Icons.menu_open_rounded : Icons.menu_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () =>
                      setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

          // Navigation List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              itemCount: _navigationItems.length,
              itemBuilder: (context, index) {
                final item = _navigationItems[index];
                final isSelected = _currentIndex == index;

                // Category header on expanded
                bool showCategoryHeader = false;
                if (!_isSidebarCollapsed) {
                  if (index == 0 ||
                      _navigationItems[index - 1].category != item.category) {
                    showCategoryHeader = true;
                  }
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showCategoryHeader)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                        child: Text(
                          item.category,
                          style: GoogleFonts.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    InkWell(
                      onTap: () => _onSelectTab(index),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        padding: EdgeInsets.symmetric(
                          horizontal: _isSidebarCollapsed ? 0 : 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: isSelected
                              ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: _isSidebarCollapsed
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          children: [
                            Icon(
                              item.icon,
                              size: 20,
                              color: isSelected ? AppColors.primary : AppColors.textSecondary,
                            ),
                            if (!_isSidebarCollapsed) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final int index;
  final String title;
  final IconData icon;
  final String category;
  _NavItem(this.index, this.title, this.icon, this.category);
}
