import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../chat/presentation/conversations_screen.dart';
import '../../daily_reports/presentation/daily_reports_screen.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../documents/presentation/documents_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../projects/presentation/projects_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  static void Function(int tabIndex)? onSwitchTab;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    MainNavigationScreen.onSwitchTab = (idx) {
      if (mounted) {
        setState(() => _currentIndex = idx);
      }
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().checkPendingNotification();
    });
  }

  @override
  void dispose() {
    if (MainNavigationScreen.onSwitchTab != null) {
      MainNavigationScreen.onSwitchTab = null;
    }
    super.dispose();
  }

  void _onSelectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(onNavigateTab: (tabIndex) {
        // Map dashboard quick actions to navigation tabs:
        // 0: Projects, 1: Tasks, 2: Reports, 3: Chat, 4: Notifications
        final targetIndex = tabIndex == 0
            ? 1
            : tabIndex == 1
                ? 2
                : tabIndex == 2
                    ? 3
                    : tabIndex == 3
                        ? 4
                        : 6;
        _onSelectTab(targetIndex);
      }),
      const ProjectsScreen(),
      const TasksScreen(),
      const DailyReportsScreen(),
      const ConversationsScreen(),
      const DocumentsScreen(),
      const NotificationsScreen(),
    ];

    final isWide = MediaQuery.of(context).size.width > 800;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: AppColors.surface,
              selectedIndex: _currentIndex,
              onDestinationSelected: _onSelectTab,
              labelType: NavigationRailLabelType.all,
              selectedLabelTextStyle: GoogleFonts.cairo(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              unselectedLabelTextStyle: GoogleFonts.cairo(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.engineering_rounded,
                    color: Colors.black87,
                    size: 28,
                  ),
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard, color: AppColors.primary),
                  label: Text('الرئيسية'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.apartment_outlined),
                  selectedIcon: Icon(Icons.apartment, color: AppColors.primary),
                  label: Text('المشاريع'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment, color: AppColors.primary),
                  label: Text('المهام'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.post_add_outlined),
                  selectedIcon: Icon(Icons.post_add, color: AppColors.primary),
                  label: Text('التقارير'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.chat_bubble_outline),
                  selectedIcon:
                      Icon(Icons.chat_bubble, color: AppColors.primary),
                  label: Text('الشات'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.folder_outlined),
                  selectedIcon: Icon(Icons.folder, color: AppColors.primary),
                  label: Text('المستندات'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.notifications_outlined),
                  selectedIcon:
                      Icon(Icons.notifications, color: AppColors.primary),
                  label: Text('الإشعارات'),
                ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1, color: AppColors.cardBorder),
            Expanded(child: screens[_currentIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex > 4 ? 0 : _currentIndex,
        onTap: (index) => _onSelectTab(index),
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        backgroundColor: AppColors.surface,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.cairo(
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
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
}
