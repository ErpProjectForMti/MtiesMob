import '../../projects/logic/projects_cubit.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/widgets/corporate_glass_background.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/api_constants.dart';

import '../../../core/network/signalr_service.dart';

import '../../../core/services/home_widget_service.dart';
import '../../../core/services/notification_service.dart';
import '../../accounting/presentation/widgets/add_expense_sheet.dart';
import '../../daily_reports/presentation/create_report_screen.dart';
import '../../attendance/logic/attendance_cubit.dart';
import '../../tasks/logic/tasks_cubit.dart';

import '../../../core/theme/app_colors.dart';

import '../../../core/help/field_guide_screen.dart';

import '../../accounting/presentation/accounting_screen.dart';

import '../../administration/presentation/administration_screen.dart';

import '../../analytics/presentation/analytics_reports_screen.dart';

import '../../approvals/presentation/approvals_center_screen.dart';

import '../../auth/data/user_model.dart';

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

import '../../attendance/presentation/attendance_screen.dart';

import '../../tickets/presentation/tickets_screen.dart';

import '../../tickets/logic/tickets_cubit.dart';

import '../../auth/presentation/security_settings_dialog.dart';

import '../../customer_portal/presentation/customer_portal_shell.dart';

import '../../ai_assistant/presentation/ai_assistant_screen.dart';

import '../../ai_assistant/services/ai_access_manager.dart';

import '../../profile/presentation/my_profile_screen.dart';

import '../../profile/presentation/people_directory_screen.dart';

import '../../search/presentation/global_search_screen.dart';

import '../../sync/data/offline_sync_service.dart';

import '../../sync/presentation/sync_center_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  static void Function(int tabIndex)? onSwitchTab;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Set<int> _visitedTabs = {0};

  bool _isSidebarCollapsed = false;

  bool _isSignalRConnected = false;

  StreamSubscription? _signalRSub;
  late final void Function(int) _switchTabCallback;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _isSignalRConnected = SignalRService().isConnected;

    if (!_isSignalRConnected) {
      SignalRService().connect();
    }

    _signalRSub = SignalRService().onConnectionStateChanged.listen((connected) {
      if (mounted) setState(() => _isSignalRConnected = connected);
    });

    AiAccessManager.notifier.addListener(_onAiAccessChanged);

    _switchTabCallback = (idx) {
      if (mounted) {
        final user = context.read<AuthCubit>().currentUser;

        if (idx == 99) {
          _showAllModulesModal(context, user);
        } else {
          _onSelectTab(idx.clamp(0, 19), user);
        }
      }
    };
    MainNavigationScreen.onSwitchTab = _switchTabCallback;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AiAccessManager.checkUserAiAccess();

      OfflineSyncService().initialize();

      NotificationService().checkPendingNotification();

      context.read<NotificationsCubit>().loadNotifications();

      context.read<ChatCubit>().loadConversations();

      // Sync Tasks & Attendance so Home Screen Widgets are live immediately
      context.read<TasksCubit>().loadTasks(silent: true);
      context.read<AttendanceCubit>().loadAllData();
      HomeWidgetService.initializeDeepLinks(_handleHomeWidgetUri);

      final currentUser = context.read<AuthCubit>().currentUser;

      if (currentUser != null) {
        showBiometricEnrollmentPromptIfNeeded(context, currentUser);
      }
    });
  }

  void _handleHomeWidgetUri(Uri uri) {
    if (!mounted) return;
    final user = context.read<AuthCubit>().currentUser;
    if (user == null) return;
    final action = uri.queryParameters['action'];
    if (action == 'create_report') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CreateReportScreen()),
      );
      return;
    }
    if (action == 'add_expense') {
      AddExpenseSheet.show(context);
      return;
    }
    final tabParam = uri.queryParameters['tab'];
    final tabIdx = int.tryParse(tabParam ?? '');
    if (tabIdx != null) {
      _onSelectTab(tabIdx.clamp(0, 19), user);
    }
  }

  void _onAiAccessChanged() {
    if (!mounted) return;

    if (_currentIndex == 19 && !AiAccessManager.isAiFeatureVisible) {
      _currentIndex = 0;
    }

    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint(
        '[MainNavigationScreen] App resumed. Refreshing real-time state and data...',
      );
      SignalRService().ensureConnected();
      context.read<NotificationsCubit>().loadNotifications(silent: true);
      TicketsCubit.instance?.loadTickets(silent: true);
      try {
        context.read<ProjectsCubit>().loadProjectsAndSites(silent: true);
      } catch (_) {}
      try {
        context.read<ChatCubit>().loadConversations(silent: true);
      } catch (_) {}
      try {
        context.read<AuthCubit>().refreshCurrentUser(silent: true);
      } catch (_) {}
      try {
        SyncService().syncDelta();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    AiAccessManager.notifier.removeListener(_onAiAccessChanged);

    _signalRSub?.cancel();
    HomeWidgetService.disposeDeepLinks();

    if (identical(MainNavigationScreen.onSwitchTab, _switchTabCallback)) {
      MainNavigationScreen.onSwitchTab = null;
    }

    super.dispose();
  }

  static const List<_NavItem> _allNavigationItems = [
    // 1. لوحات القيادة ومساحة العمل
    _NavItem(
      0,

      'الرئيسية',

      Icons.dashboard_rounded,

      'لوحات القيادة ومساحة العمل',
    ),

    _NavItem(
      1,

      'مساحة عملي الميدانية',

      Icons.person_pin_circle_rounded,

      'لوحات القيادة ومساحة العمل',
    ),

    _NavItem(
      2,

      'مركز الاعتمادات والموافقات',

      Icons.rate_review_rounded,

      'لوحات القيادة ومساحة العمل',

      allowedRoles: ['GeneralManager', 'ProjectManager'],

      requiredPermission: 'Approvals.View',
    ),

    // 2. العمليات الميدانية والتنفيذ
    _NavItem(
      3,

      'المشاريع والمعالم',

      Icons.apartment_rounded,

      'العمليات الميدانية والتنفيذ',
    ),

    _NavItem(
      4,

      'المواقع والعمليات',

      Icons.location_city_rounded,

      'العمليات الميدانية والتنفيذ',

      allowedRoles: [
        'GeneralManager',
        'ProjectManager',
        'SiteEngineer',
        'SoftwareEngineer',
        'Maintenance',
      ],
    ),

    _NavItem(
      5,

      'التقارير اليومية',

      Icons.post_add_rounded,

      'العمليات الميدانية والتنفيذ',

      allowedRoles: [
        'GeneralManager',
        'ProjectManager',
        'SiteEngineer',
        'SoftwareEngineer',
        'TechnicalOffice',
      ],
    ),

    _NavItem(
      6,

      'مركز المهام والتكليفات',

      Icons.assignment_rounded,

      'العمليات الميدانية والتنفيذ',
    ),

    _NavItem(
      16,

      'تذاكر الدعم وبلاغات الأعطال',

      Icons.confirmation_number_rounded,

      'العمليات الميدانية والتنفيذ',
    ),

    _NavItem(
      17,

      'الحضور وسجلات الدوام',

      Icons.fingerprint_rounded,

      'العمليات الميدانية والتنفيذ',
    ),

    // 3. الشؤون الهندسية واللوجستية
    _NavItem(
      7,

      'المكتب الفني والمخططات',

      Icons.architecture_rounded,

      'الشؤون الهندسية واللوجستية',

      allowedRoles: [
        'GeneralManager',
        'ProjectManager',
        'TechnicalOffice',
        'SiteEngineer',
        'SoftwareEngineer',
      ],
    ),

    _NavItem(
      8,

      'المستندات والملفات السحابية',

      Icons.folder_special_rounded,

      'الشؤون الهندسية واللوجستية',
    ),

    _NavItem(
      9,

      'المواد والمستودعات',

      Icons.warehouse_rounded,

      'الشؤون الهندسية واللوجستية',

      allowedRoles: [
        'GeneralManager',
        'ProjectManager',
        'SiteEngineer',
        'SoftwareEngineer',
        'Maintenance',
      ],
    ),

    _NavItem(
      19,

      'المساعد الذكي (MTI Intelligence)',

      Icons.psychology_rounded,

      'الشؤون الهندسية واللوجستية',
    ),

    // 4. الإدارة المالية والتحليلات
    _NavItem(
      10,

      'الإدارة المالية والمستخلصات',

      Icons.account_balance_rounded,

      'الإدارة المالية والتحليلات',

      allowedRoles: [
        'GeneralManager',
        'Accounting',
      ],

      requiredPermission: 'Accounting.View',
    ),

    _NavItem(
      15,

      'تقارير وتحليلات المشروعات',

      Icons.analytics_rounded,

      'الإدارة المالية والتحليلات',

      allowedRoles: ['GeneralManager'],

      requiredPermission: 'Analytics.View',
    ),

    // 5. الاتصال والتنظيم الإداري
    _NavItem(
      11,

      'المحادثات والشات',

      Icons.chat_bubble_rounded,

      'الاتصال والتنظيم الإداري',
    ),

    _NavItem(
      12,

      'مركز الإشعارات',

      Icons.notifications_active_rounded,

      'الاتصال والتنظيم الإداري',
    ),

    _NavItem(
      13,

      'الهيكل التنظيمي ومصفوفة المسؤوليات',

      Icons.corporate_fare_rounded,

      'الاتصال والتنظيم الإداري',

      allowedRoles: [
        'GeneralManager',
        'ProjectManager',
      ],

      requiredPermission: 'Organization.View',
    ),

    _NavItem(
      14,

      'إدارة النظام والرقابة',

      Icons.admin_panel_settings_rounded,

      'الاتصال والتنظيم الإداري',

      allowedRoles: ['GeneralManager'],

      requiredPermission: 'Administration.View',
    ),

    _NavItem(
      18,

      'دليل الزملاء وفريق العمل',

      Icons.people_alt_rounded,

      'الاتصال والتنظيم الإداري',
    ),
  ];

  List<_NavItem> _getFilteredNavItems(UserModel? user) {
    var items = _allNavigationItems;

    if (!AiAccessManager.isAiFeatureVisible) {
      items = items.where((it) => it.index != 19).toList();
    }

    if (user == null) {
      return items.where((item) => item.allowedRoles.isEmpty).toList();
    }
    if (user.isAdmin) return items;

    return items.where((item) {
      if (item.allowedRoles.isEmpty) return true;

      final hasRole = user.hasAnyRole(item.allowedRoles);

      final hasPerm =
          item.requiredPermission != null &&
          user.hasPermission(item.requiredPermission!);

      return hasRole || hasPerm;
    }).toList();
  }

  bool _isModuleAllowed(int moduleIndex, UserModel? user) {
    if (moduleIndex == 19 && !AiAccessManager.isAiFeatureVisible) {
      return false;
    }

    final item = _allNavigationItems.firstWhere(
      (it) => it.index == moduleIndex,

      orElse: () => _allNavigationItems[0],
    );

    if (user == null) return item.allowedRoles.isEmpty;

    if (user.isAdmin) return true;

    if (item.allowedRoles.isEmpty) return true;

    return user.hasAnyRole(item.allowedRoles) ||
        (item.requiredPermission != null &&
            user.hasPermission(item.requiredPermission!));
  }

  void _onSelectTab(int index, [UserModel? user]) {
    if (index == 16) {
      context.read<TicketsCubit>().markTicketsAsSeen();
    }

    if (user != null && !_isModuleAllowed(index, user)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'عفواً، حسابك لا يمتلك صلاحية الوصول إلى هذا القسم.',

            style: GoogleFonts.cairo(),
          ),

          backgroundColor: AppColors.rose,

          duration: const Duration(seconds: 2),
        ),
      );

      return;
    }

    setState(() {
      _visitedTabs.add(index);
      _currentIndex = index;
    });
  }

  void _showAllModulesModal(BuildContext context, UserModel? user) {
    final filteredItems = _getFilteredNavItems(user);

    // Group items by category

    final groupedCategories = <String, List<_NavItem>>{};

    for (final item in filteredItems) {
      groupedCategories.putIfAbsent(item.category, () => []).add(item);
    }

    showModalBottomSheet(
      context: context,

      isScrollControlled: true,

      backgroundColor: AppColors.surface,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),

      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.8,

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

                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Icon(
                        Icons.grid_view_rounded,

                        color: AppColors.primaryText,

                        size: 22,
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          'أقسام ووحدات المنظومة (${filteredItems.length} وحدة متاحة)',

                          style: GoogleFonts.cairo(
                            fontSize: 14,

                            fontWeight: FontWeight.bold,

                            color: AppColors.textPrimary,
                          ),

                          maxLines: 1,

                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      IconButton(
                        icon: const Icon(Icons.close, size: 20),

                        padding: EdgeInsets.zero,

                        constraints: const BoxConstraints(),

                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),

                  Divider(height: 16, color: AppColors.cardBorder),

                  // Dedicated Field Guide Hub Card
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);

                      FieldGuideScreen.showAsModal(context);
                    },

                    borderRadius: BorderRadius.circular(12),

                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,

                        vertical: 10,
                      ),

                      margin: const EdgeInsets.only(bottom: 12),

                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.18),

                            AppColors.card,
                          ],

                          begin: Alignment.topRight,

                          end: Alignment.bottomLeft,
                        ),

                        borderRadius: BorderRadius.circular(12),

                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.4),
                        ),
                      ),

                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),

                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.2),

                              borderRadius: BorderRadius.circular(8),
                            ),

                            child: Icon(
                              Icons.menu_book_rounded,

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
                                  'دليل الاستخدام والتشغيل الميداني',

                                  style: GoogleFonts.cairo(
                                    fontSize: 12,

                                    fontWeight: FontWeight.bold,

                                    color: AppColors.textPrimary,
                                  ),

                                  maxLines: 1,

                                  overflow: TextOverflow.ellipsis,
                                ),

                                Text(
                                  'شرح شامل لكافة شاشات وأزرار المنظومة خطوة بخطوة',

                                  style: GoogleFonts.cairo(
                                    fontSize: 10,

                                    color: AppColors.textSecondary,
                                  ),

                                  maxLines: 1,

                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 6),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,

                              vertical: 4,
                            ),

                            decoration: BoxDecoration(
                              color: AppColors.primary,

                              borderRadius: BorderRadius.circular(6),
                            ),

                            child: Text(
                              'افتح الدليل',

                              style: GoogleFonts.cairo(
                                fontSize: 10,

                                fontWeight: FontWeight.bold,

                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Biometric Security Management Card (Mobile Fast-Access)
                  if (user != null)
                    InkWell(
                      onTap: () {
                        Navigator.pop(ctx);

                        SecuritySettingsDialog.show(context, user);
                      },

                      borderRadius: BorderRadius.circular(12),

                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,

                          vertical: 10,
                        ),

                        margin: const EdgeInsets.only(bottom: 12),

                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.1),

                          borderRadius: BorderRadius.circular(12),

                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.35),
                          ),
                        ),

                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),

                              decoration: BoxDecoration(
                                color: AppColors.emerald.withValues(alpha: 0.2),

                                borderRadius: BorderRadius.circular(8),
                              ),

                              child: Icon(
                                Icons.fingerprint_rounded,

                                color: AppColors.emerald,

                                size: 20,
                              ),
                            ),

                            const SizedBox(width: 10),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  Text(
                                    'إعدادات البصمة وأمان الجهاز',

                                    style: GoogleFonts.cairo(
                                      fontSize: 12,

                                      fontWeight: FontWeight.bold,

                                      color: AppColors.textPrimary,
                                    ),

                                    maxLines: 1,

                                    overflow: TextOverflow.ellipsis,
                                  ),

                                  Text(
                                    'تفعيل البصمة البيومترية وإدارة الأجهزة المعتمدة',

                                    style: GoogleFonts.cairo(
                                      fontSize: 10,

                                      color: AppColors.textSecondary,
                                    ),

                                    maxLines: 1,

                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),

                            Icon(
                              Icons.arrow_back_ios_new_rounded,

                              size: 13,

                              color: AppColors.emerald,
                            ),
                          ],
                        ),
                      ),
                    ),

                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,

                      itemCount: groupedCategories.length,

                      itemBuilder: (context, catIdx) {
                        final categoryName = groupedCategories.keys.elementAt(
                          catIdx,
                        );

                        final items = groupedCategories[categoryName]!;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 10,

                                bottom: 8,
                              ),

                              child: Row(
                                children: [
                                  Container(
                                    width: 3.5,

                                    height: 14,

                                    decoration: BoxDecoration(
                                      color: AppColors.primary,

                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  Text(
                                    categoryName,

                                    style: GoogleFonts.cairo(
                                      fontSize: 12,

                                      fontWeight: FontWeight.bold,

                                      color: AppColors.primaryText,
                                    ),
                                  ),

                                  const SizedBox(width: 6),

                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,

                                      vertical: 1,
                                    ),

                                    decoration: BoxDecoration(
                                      color: AppColors.cardBorder.withValues(
                                        alpha: 0.5,
                                      ),

                                      borderRadius: BorderRadius.circular(10),
                                    ),

                                    child: Text(
                                      '${items.length}',

                                      style: GoogleFonts.cairo(
                                        fontSize: 10,

                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            GridView.builder(
                              shrinkWrap: true,

                              physics: const NeverScrollableScrollPhysics(),

                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,

                                    crossAxisSpacing: 8,

                                    mainAxisSpacing: 8,

                                    childAspectRatio: 0.95,
                                  ),

                              itemCount: items.length,

                              itemBuilder: (context, idx) {
                                final item = items[idx];

                                final isSelected = _currentIndex == item.index;

                                return InkWell(
                                  onTap: () {
                                    Navigator.pop(ctx);

                                    _onSelectTab(item.index, user);
                                  },

                                  borderRadius: BorderRadius.circular(12),

                                  child: Container(
                                    decoration: BoxDecoration(
                                      color:
                                          isSelected
                                              ? AppColors.primary.withValues(
                                                alpha: 0.15,
                                              )
                                              : AppColors.card,

                                      borderRadius: BorderRadius.circular(12),

                                      border: Border.all(
                                        color:
                                            isSelected
                                                ? AppColors.primary
                                                : AppColors.cardBorder,
                                      ),
                                    ),

                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,

                                      vertical: 6,
                                    ),

                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,

                                      children: [
                                        Builder(
                                          builder: (context) {
                                            Widget iconWidget = Icon(
                                              item.icon,

                                              color:
                                                  isSelected
                                                      ? AppColors.primary
                                                      : AppColors.textSecondary,

                                              size: 22,
                                            );

                                            if (item.index == 16) {
                                              final tState =
                                                  context
                                                      .watch<TicketsCubit>()
                                                      .state;

                                              final unread =
                                                  tState is TicketsLoaded
                                                      ? tState.unreadCount
                                                      : 0;

                                              if (unread > 0) {
                                                iconWidget = Badge(
                                                  label: Text(
                                                    unread > 99
                                                        ? '99+'
                                                        : unread.toString(),

                                                    style: GoogleFonts.cairo(
                                                      fontSize: 8.5,

                                                      fontWeight:
                                                          FontWeight.bold,

                                                      color: Colors.white,
                                                    ),
                                                  ),

                                                  backgroundColor:
                                                      AppColors.rose,

                                                  offset: const Offset(4, -4),

                                                  child: iconWidget,
                                                );
                                              }
                                            }

                                            return iconWidget;
                                          },
                                        ),

                                        const SizedBox(height: 4),

                                        Text(
                                          item.title,

                                          textAlign: TextAlign.center,

                                          maxLines: 2,

                                          overflow: TextOverflow.ellipsis,

                                          style: GoogleFonts.cairo(
                                            fontSize: 9.5,

                                            height: 1.2,

                                            fontWeight:
                                                isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,

                                            color:
                                                isSelected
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
                          ],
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

      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),

              side: BorderSide(color: AppColors.cardBorder),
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

                child: Text(
                  'تسجيل الخروج',

                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildAccessDeniedView(String moduleName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Container(
              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                color: AppColors.rose.withValues(alpha: 0.1),

                shape: BoxShape.circle,
              ),

              child: Icon(
                Icons.lock_person_rounded,

                size: 60,

                color: AppColors.rose,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'غير مصرح بالوصول لهذا القسم',

              style: GoogleFonts.cairo(
                fontSize: 18,

                fontWeight: FontWeight.bold,

                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'حسابك الحالي لا يمتلك الصلاحيات المطلوبة للوصول إلى قسم "$moduleName".\nيرجى مراجعة مدير النظام (Administrator) إذا كان يتطلب عملك الوصول لهذه البيانات.',

              textAlign: TextAlign.center,

              style: GoogleFonts.cairo(
                fontSize: 13,

                color: AppColors.textSecondary,

                height: 1.5,
              ),
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,

                foregroundColor: AppColors.textPrimary,

                padding: const EdgeInsets.symmetric(
                  horizontal: 20,

                  vertical: 12,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              icon: const Icon(Icons.dashboard_rounded, size: 18),

              label: Text(
                'العودة إلى لوحة القيادة (Dashboard)',

                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),

              onPressed: () => _onSelectTab(0),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;

    if (user != null && user.isCustomer) {
      return const CustomerPortalShell();
    }

    final isWide = MediaQuery.of(context).size.width >= 850;

    // Safety check: if current index is restricted for this user, fallback to Dashboard (0)

    if (user != null && !_isModuleAllowed(_currentIndex, user)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _currentIndex = 0);
      });
    }

    final screens = [
      DashboardScreen(
        onNavigateTab: (tabIndex) {
          if (tabIndex == 99) {
            _showAllModulesModal(context, user);

            return;
          }

          _onSelectTab(tabIndex.clamp(0, 19), user);
        },
      ),

      _visitedTabs.contains(1)
          ? const MyWorkspaceScreen()
          : const SizedBox.shrink(),

      !_visitedTabs.contains(2)
          ? const SizedBox.shrink()
          : _isModuleAllowed(2, user)
          ? const ApprovalsCenterScreen()
          : _buildAccessDeniedView('مركز الاعتمادات والموافقات'),

      _visitedTabs.contains(3)
          ? const ProjectsScreen()
          : const SizedBox.shrink(),

      !_visitedTabs.contains(4)
          ? const SizedBox.shrink()
          : _isModuleAllowed(4, user)
          ? const SitesOperationsScreen()
          : _buildAccessDeniedView('إدارة المواقع والعمليات'),

      !_visitedTabs.contains(5)
          ? const SizedBox.shrink()
          : _isModuleAllowed(5, user)
          ? const DailyReportsScreen()
          : _buildAccessDeniedView('التقارير اليومية للمواقع'),

      _visitedTabs.contains(6)
          ? const TasksScreen()
          : const SizedBox.shrink(),

      !_visitedTabs.contains(7)
          ? const SizedBox.shrink()
          : _isModuleAllowed(7, user)
          ? const TechnicalOfficeScreen()
          : _buildAccessDeniedView('المكتب الفني والـ CAD'),

      _visitedTabs.contains(8)
          ? const DocumentsScreen()
          : const SizedBox.shrink(),

      !_visitedTabs.contains(9)
          ? const SizedBox.shrink()
          : _isModuleAllowed(9, user)
          ? const MaterialsAssetsScreen()
          : _buildAccessDeniedView('إدارة المواد والمستودعات'),

      !_visitedTabs.contains(10)
          ? const SizedBox.shrink()
          : _isModuleAllowed(10, user)
          ? const AccountingScreen()
          : _buildAccessDeniedView('الإدارة المالية والمستخلصات'),

      _visitedTabs.contains(11)
          ? const ConversationsScreen()
          : const SizedBox.shrink(),

      _visitedTabs.contains(12)
          ? const NotificationsScreen()
          : const SizedBox.shrink(),

      !_visitedTabs.contains(13)
          ? const SizedBox.shrink()
          : _isModuleAllowed(13, user)
          ? const OrganizationScreen()
          : _buildAccessDeniedView('الهيكل التنظيمي ومصفوفة RACI'),

      !_visitedTabs.contains(14)
          ? const SizedBox.shrink()
          : _isModuleAllowed(14, user)
          ? const AdministrationScreen()
          : _buildAccessDeniedView('إدارة النظام والرقابة'),

      !_visitedTabs.contains(15)
          ? const SizedBox.shrink()
          : _isModuleAllowed(15, user)
          ? const AnalyticsReportsScreen()
          : _buildAccessDeniedView('التقارير والتحليلات المتقدمة'),

      _visitedTabs.contains(16)
          ? const TicketsScreen()
          : const SizedBox.shrink(),

      _visitedTabs.contains(17)
          ? const AttendanceScreen()
          : const SizedBox.shrink(),

      _visitedTabs.contains(18)
          ? const PeopleDirectoryScreen()
          : const SizedBox.shrink(),

      !_visitedTabs.contains(19)
          ? const SizedBox.shrink()
          : _isModuleAllowed(19, user)
          ? const AiAssistantScreen()
          : _buildAccessDeniedView('المساعد الذكي (MTI Intelligence)'),
    ];

    if (isWide) {
      return Scaffold(
        body: Column(
          children: [
            // Enterprise Topbar
            _buildEnterpriseTopbar(user),

            Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

            // Main Content Area with Sidebar
            Expanded(
              child: Row(
                children: [
                  _buildEnterpriseSidebar(user),

                  VerticalDivider(
                    thickness: 1,

                    width: 1,

                    color: AppColors.cardBorder,
                  ),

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

    // Mobile / Narrow Layout:

    // Determine bottom navigation selected index

    // 0: الرئيسية (0), 1: المشاريع (3), 2: المهام (6), 3: الشات (11), 4: الأقسام (Other)

    int mobileBarIndex;

    if (_currentIndex == 0) {
      mobileBarIndex = 0;
    } else if (_currentIndex == 3) {
      mobileBarIndex = 1;
    } else if (_currentIndex == 6) {
      mobileBarIndex = 2;
    } else if (_currentIndex == 11) {
      mobileBarIndex = 3;
    } else {
      mobileBarIndex = 4; // Any other sub-module highlights "الأقسام"
    }

    return PopScope(
      canPop: _currentIndex == 0,

      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) {
          _onSelectTab(0, user);
        }
      },

      child: Scaffold(
        // Clean mobile layout without redundant nested AppBar!
        body: CorporateGlassBackground(
          logoOpacity: 0.22,

          child: IndexedStack(index: _currentIndex, children: screens),
        ),

        floatingActionButton:
            AiAccessManager.isAiFeatureVisible && _currentIndex == 0
                ? FloatingActionButton(
                  heroTag: 'mti_ai_fab',

                  backgroundColor: AppColors.royalBlue,

                  foregroundColor: Colors.white,

                  elevation: 4,

                  onPressed: () => _onSelectTab(19, user),

                  tooltip: 'المساعد الذكي (MTI Intelligence)',

                  child: const Icon(Icons.auto_awesome_rounded),
                )
                : null,

        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(color: AppColors.cardBorder, width: 1),
            ),
          ),
          child: BottomNavigationBar(
            currentIndex: mobileBarIndex,
            onTap: (navIdx) {
              if (navIdx == 0) {
                _onSelectTab(0, user);
              } else if (navIdx == 1) {
                _onSelectTab(3, user);
              } else if (navIdx == 2) {
                _onSelectTab(6, user);
              } else if (navIdx == 3) {
                _onSelectTab(11, user);
              } else if (navIdx == 4) {
                _showAllModulesModal(context, user);
              }
            },
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textMuted,
            backgroundColor: AppColors.surface,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedLabelStyle: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
            unselectedLabelStyle: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            items: [
              BottomNavigationBarItem(
                icon: const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Icon(Icons.home_outlined),
                ),
                activeIcon: Container(
                  width: 48,
                  height: 28,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(Icons.home_rounded, size: 22),
                ),
                label: 'الرئيسية',
              ),
              BottomNavigationBarItem(
                icon: const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Icon(Icons.business_center_outlined),
                ),
                activeIcon: Container(
                  width: 48,
                  height: 28,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(Icons.business_center_rounded, size: 22),
                ),
                label: 'المشاريع',
              ),
              BottomNavigationBarItem(
                icon: const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Icon(Icons.assignment_outlined),
                ),
                activeIcon: Container(
                  width: 48,
                  height: 28,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(Icons.assignment_rounded, size: 22),
                ),
                label: 'المهام',
              ),
              BottomNavigationBarItem(
                icon: const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Icon(Icons.chat_bubble_outline_rounded),
                ),
                activeIcon: Container(
                  width: 48,
                  height: 28,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(Icons.chat_bubble_rounded, size: 22),
                ),
                label: 'المحادثات',
              ),
              BottomNavigationBarItem(
                icon: const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Icon(Icons.grid_view_outlined),
                ),
                activeIcon: Container(
                  width: 48,
                  height: 28,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(Icons.grid_view_rounded, size: 22),
                ),
                label: 'الأقسام',
              ),
            ],
          ),
        ),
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

            child: Icon(
              Icons.engineering_rounded,

              color: AppColors.textPrimary,

              size: 24,
            ),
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

                style: GoogleFonts.cairo(
                  fontSize: 10,

                  color: AppColors.textMuted,
                ),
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
                color: (_isSignalRConnected
                        ? AppColors.emerald
                        : AppColors.rose)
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

                    color:
                        _isSignalRConnected
                            ? AppColors.emerald
                            : AppColors.rose,
                  ),
                ),

                const SizedBox(width: 6),

                Text(
                  _isSignalRConnected
                      ? 'متصل بالشبكة المباشرة'
                      : 'جاري الاتصال...',

                  style: GoogleFonts.cairo(
                    fontSize: 11,

                    fontWeight: FontWeight.bold,

                    color:
                        _isSignalRConnected
                            ? AppColors.emerald
                            : AppColors.rose,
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

              side: BorderSide(color: AppColors.cardBorder),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),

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

          // Offline Sync Badge
          ValueListenableBuilder<int>(
            valueListenable: OfflineSyncService().pendingCountNotifier,

            builder: (context, pendingCount, _) {
              if (pendingCount == 0) return const SizedBox.shrink();

              return Container(
                margin: const EdgeInsets.only(left: 10),

                child: ActionChip(
                  avatar: Icon(
                    Icons.cloud_upload_outlined,

                    size: 16,

                    color: AppColors.primaryText,
                  ),

                  label: Text(
                    'مزامنة معلقة ($pendingCount)',

                    style: GoogleFonts.cairo(
                      fontSize: 11,

                      fontWeight: FontWeight.bold,

                      color: AppColors.primaryText,
                    ),
                  ),

                  backgroundColor: AppColors.secondary.withValues(alpha: 0.12),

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

          const SizedBox(width: 8),

          // Global Search Icon
          IconButton(
            tooltip: 'البحث الشامل',

            icon: const Icon(Icons.search_rounded, size: 22),

            onPressed:
                () => Navigator.push(
                  context,

                  MaterialPageRoute(builder: (_) => const GlobalSearchScreen()),
                ),
          ),

          const SizedBox(width: 4),

          // Direct Chat Icon
          IconButton(
            tooltip: 'المحادثات والشات الفوري',

            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),

            onPressed: () => _onSelectTab(11, user is UserModel ? user : null),
          ),

          // Notifications Icon with live unread badge
          BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, notifState) {
              int unreadCount = 0;

              if (notifState is NotificationsLoaded) {
                unreadCount = notifState.unreadCount;
              }

              return IconButton(
                tooltip: 'مركز الإشعارات',

                icon: Badge(
                  isLabelVisible: unreadCount > 0,

                  label: Text(
                    unreadCount > 99 ? '99+' : unreadCount.toString(),

                    style: GoogleFonts.cairo(
                      fontSize: 10,

                      fontWeight: FontWeight.bold,

                      color: Colors.white,
                    ),
                  ),

                  backgroundColor: AppColors.rose,

                  child: const Icon(Icons.notifications_outlined, size: 22),
                ),

                onPressed:
                    () => _onSelectTab(12, user is UserModel ? user : null),
              );
            },
          ),

          const SizedBox(width: 14),

          // User Profile Card & Role Pill
          if (user != null) ...[
            InkWell(
              onTap:
                  () => Navigator.push(
                    context,

                    MaterialPageRoute(builder: (_) => const MyProfileScreen()),
                  ),

              borderRadius: BorderRadius.circular(10),

              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,

                  vertical: 6,
                ),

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
                        user.fullName.isNotEmpty
                            ? user.fullName[0].toUpperCase()
                            : 'U',

                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,

                          color: AppColors.textPrimary,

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
                          user.jobTitle ??
                              (user.roles.isNotEmpty
                                  ? user.roles.first
                                  : 'عضو الفريق'),

                          style: GoogleFonts.cairo(
                            fontSize: 10,

                            color: AppColors.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 8),
          ],

          // Security & Biometric Devices Button
          IconButton(
            tooltip: 'الأمان وتسجيل الدخول الحيوي',

            icon: Icon(
              Icons.shield_outlined,

              color: AppColors.primaryText,

              size: 20,
            ),

            onPressed: () {
              final u = context.read<AuthCubit>().currentUser;

              if (u != null) {
                SecuritySettingsDialog.show(context, u);
              }
            },
          ),

          // Logout Button
          IconButton(
            tooltip: 'تسجيل الخروج',

            icon: Icon(
              Icons.logout_rounded,

              color: AppColors.rose,

              size: 20,
            ),

            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEnterpriseSidebar(UserModel? user) {
    final filteredItems = _getFilteredNavItems(user);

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
                  _isSidebarCollapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,

              children: [
                if (!_isSidebarCollapsed)
                  Text(
                    'وحدات المنظومة (${filteredItems.length})',

                    style: GoogleFonts.cairo(
                      fontSize: 12,

                      fontWeight: FontWeight.bold,

                      color: AppColors.textMuted,
                    ),
                  ),

                IconButton(
                  icon: Icon(
                    _isSidebarCollapsed
                        ? Icons.menu_open_rounded
                        : Icons.menu_rounded,

                    size: 20,

                    color: AppColors.textSecondary,
                  ),

                  onPressed:
                      () => setState(
                        () => _isSidebarCollapsed = !_isSidebarCollapsed,
                      ),
                ),
              ],
            ),
          ),

          Divider(height: 1, thickness: 1, color: AppColors.cardBorder),

          // Navigation List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),

              itemCount: filteredItems.length,

              itemBuilder: (context, index) {
                final item = filteredItems[index];

                final isSelected = _currentIndex == item.index;

                // Category header on expanded

                bool showCategoryHeader = false;

                if (!_isSidebarCollapsed) {
                  if (index == 0 ||
                      filteredItems[index - 1].category != item.category) {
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
                      onTap: () => _onSelectTab(item.index, user),

                      borderRadius: BorderRadius.circular(10),

                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 2),

                        padding: EdgeInsets.symmetric(
                          horizontal: _isSidebarCollapsed ? 0 : 12,

                          vertical: 10,
                        ),

                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? AppColors.primary.withValues(alpha: 0.15)
                                  : Colors.transparent,

                          borderRadius: BorderRadius.circular(10),

                          border:
                              isSelected
                                  ? Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.4,
                                    ),
                                  )
                                  : null,
                        ),

                        child: Row(
                          mainAxisAlignment:
                              _isSidebarCollapsed
                                  ? MainAxisAlignment.center
                                  : MainAxisAlignment.start,

                          children: [
                            Builder(
                              builder: (context) {
                                Widget iconWidget = Icon(
                                  item.icon,

                                  size: 20,

                                  color:
                                      isSelected
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                );

                                if (item.index == 16) {
                                  final tState =
                                      context.watch<TicketsCubit>().state;

                                  final unread =
                                      tState is TicketsLoaded
                                          ? tState.unreadCount
                                          : 0;

                                  if (unread > 0) {
                                    iconWidget = Badge(
                                      label: Text(
                                        unread > 99 ? '99+' : unread.toString(),

                                        style: GoogleFonts.cairo(
                                          fontSize: 8,

                                          fontWeight: FontWeight.bold,

                                          color: Colors.white,
                                        ),
                                      ),

                                      backgroundColor: AppColors.rose,

                                      offset: const Offset(3, -3),

                                      child: iconWidget,
                                    );
                                  }
                                }

                                return iconWidget;
                              },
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

                                    fontWeight:
                                        isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,

                                    color:
                                        isSelected
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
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

  final List<String> allowedRoles;

  final String? requiredPermission;

  const _NavItem(
    this.index,

    this.title,

    this.icon,

    this.category, {

    this.allowedRoles = const [],

    this.requiredPermission,
  });
}
