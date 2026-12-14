import '../../../core/network/signalr_service.dart';
import '../../profile/presentation/my_profile_screen.dart';

import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/storage/storage_service.dart';

import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/widgets/corporate_glass_background.dart';

import '../../auth/logic/auth_cubit.dart';

import '../../auth/presentation/security_settings_dialog.dart';

import '../../search/presentation/global_search_screen.dart';

import '../logic/customer_portal_cubit.dart';

import 'screens/create_customer_dialog.dart';

import 'screens/customer_dashboard_screen.dart';

import 'screens/customer_documents_screen.dart';

import 'screens/customer_projects_screen.dart';

import 'screens/customer_tickets_screen.dart';

class CustomerPortalShell extends StatefulWidget {
  const CustomerPortalShell({super.key});

  @override
  State<CustomerPortalShell> createState() => _CustomerPortalShellState();
}

class _CustomerPortalShellState extends State<CustomerPortalShell>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CustomerPortalCubit>().loadPortalData();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SignalRService().ensureConnected();
      context.read<CustomerPortalCubit>().loadPortalData(silent: true);
      try {
        context.read<AuthCubit>().refreshCurrentUser(silent: true);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;

    return BlocBuilder<CustomerPortalCubit, CustomerPortalState>(
      builder: (context, state) {
        final cubit = context.read<CustomerPortalCubit>();

        Widget body;

        if ((state is CustomerPortalLoading ||
                state is CustomerPortalInitial) &&
            state is! CustomerPortalLoaded) {
          body = const Center(
            child: CircularProgressIndicator(color: AppColors.royalBlue),
          );
        } else if (state is CustomerPortalError &&
            state is! CustomerPortalLoaded) {
          body = Center(
            child: Padding(
              padding: const EdgeInsets.all(24),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  const Icon(
                    Icons.error_outline_rounded,

                    color: AppColors.rose,

                    size: 48,
                  ),

                  const SizedBox(height: 12),

                  Text(state.message, style: GoogleFonts.cairo(fontSize: 14)),

                  const SizedBox(height: 16),

                  ElevatedButton(
                    onPressed: () => cubit.loadPortalData(),

                    child: Text(
                      'إعادة المحاولة',

                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          );
        } else {
          final loaded =
              state is CustomerPortalLoaded
                  ? state
                  : const CustomerPortalLoaded();

          switch (_currentIndex) {
            case 0:
              body = CustomerDashboardScreen(
                dashboard: loaded.dashboard,

                onRefresh: () => cubit.loadPortalData(),

                onNavigateTab: (idx) => setState(() => _currentIndex = idx),
              );

              break;

            case 1:
              body = CustomerProjectsScreen(
                projects: loaded.projects,

                sites: loaded.sites,

                onRefresh: () => cubit.loadPortalData(),
              );

              break;

            case 2:
              body = CustomerDocumentsScreen(
                documents: loaded.documents,

                onRefresh: () => cubit.loadPortalData(),
              );

              break;

            case 3:
              body = CustomerTicketsScreen(
                tickets: loaded.tickets,

                projects: loaded.projects,

                sites: loaded.sites,

                onRefresh: () => cubit.loadPortalData(),
              );

              break;

            default:
              body = const SizedBox.shrink();
          }
        }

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
              actionsIconTheme: const IconThemeData(color: AppColors.textPrimary),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بوابة عملاء MTI الهندسية',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    user != null
                        ? '${user.fullName} • وصول عميل معتمد'
                        : 'بوابة المتابعة المباشرة',

                    style: GoogleFonts.cairo(
                      fontSize: 10,

                      fontWeight: FontWeight.w600,

                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),

              actions: [
                if (user?.isAdmin == true || user?.isProjectManager == true)
                  IconButton(
                    tooltip: 'إضافة عميل جديد',

                    icon: const Icon(Icons.person_add_alt_1_rounded),

                    onPressed: () async {
                      final created = await CreateCustomerDialog.show(context);

                      if (created != null && context.mounted) {
                        cubit.loadPortalData();
                      }
                    },
                  ),

                IconButton(
                  tooltip: 'البحث الشامل',

                  icon: const Icon(Icons.search_rounded),

                  onPressed: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) => const GlobalSearchScreen(),
                      ),
                    );
                  },
                ),

                if (user != null)
                  IconButton(
                    tooltip: 'إعدادات الأمان والأجهزة',

                    icon: const Icon(Icons.security_rounded),

                    onPressed: () {
                      SecuritySettingsDialog.show(context, user);
                    },
                  ),

                IconButton(
                  tooltip: 'الملف الشخصي',

                  icon:
                      user?.avatarUrl.isNotEmpty == true
                          ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: user!.avatarUrl,
                              httpHeaders: StorageService.authHeaders,

                              width: 28,

                              height: 28,

                              fit: BoxFit.cover,

                              placeholder:
                                  (_, __) => const Icon(
                                    Icons.account_circle_outlined,

                                    size: 28,
                                  ),

                              errorWidget:
                                  (_, __, ___) => CircleAvatar(
                                    radius: 14,

                                    backgroundColor: AppColors.royalBlue
                                        .withValues(alpha: 0.15),

                                    child: Text(
                                      user.fullName.isNotEmpty
                                          ? user.fullName[0].toUpperCase()
                                          : 'U',

                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.bold,

                                        fontSize: 12,

                                        color: AppColors.royalBlue,
                                      ),
                                    ),
                                  ),
                            ),
                          )
                          : const Icon(Icons.account_circle_outlined),

                  onPressed: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) => const MyProfileScreen(),
                      ),
                    );
                  },
                ),

                IconButton(
                  tooltip: 'تسجيل الخروج',

                  icon: const Icon(Icons.logout_rounded),

                  onPressed: () {
                    context.read<AuthCubit>().logout();
                  },
                ),
              ],
            ),

            body: CorporateGlassBackground(child: body),

            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),

                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.95)),
                ),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),

                    blurRadius: 10,

                    offset: const Offset(0, -2),
                  ),
                ],
              ),

              child: NavigationBar(
                selectedIndex: _currentIndex,

                onDestinationSelected:
                    (idx) => setState(() => _currentIndex = idx),

                backgroundColor: Colors.transparent,

                elevation: 0,

                indicatorColor: AppColors.royalBlue.withValues(alpha: 0.15),

                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),

                    selectedIcon: Icon(
                      Icons.dashboard_rounded,

                      color: AppColors.royalBlue,
                    ),

                    label: 'الرئيسية',
                  ),

                  NavigationDestination(
                    icon: Icon(Icons.apartment_outlined),

                    selectedIcon: Icon(
                      Icons.apartment_rounded,

                      color: AppColors.royalBlue,
                    ),

                    label: 'مشاريعي',
                  ),

                  NavigationDestination(
                    icon: Icon(Icons.description_outlined),

                    selectedIcon: Icon(
                      Icons.description_rounded,

                      color: AppColors.royalBlue,
                    ),

                    label: 'المستندات',
                  ),

                  NavigationDestination(
                    icon: Icon(Icons.support_agent_outlined),

                    selectedIcon: Icon(
                      Icons.support_agent_rounded,

                      color: AppColors.royalBlue,
                    ),

                    label: 'التذاكر',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
