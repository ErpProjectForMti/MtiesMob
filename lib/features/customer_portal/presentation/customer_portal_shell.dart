import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../auth/presentation/security_settings_dialog.dart';
import '../../search/presentation/global_search_screen.dart';
import '../logic/customer_portal_cubit.dart';
import 'screens/customer_dashboard_screen.dart';
import 'screens/customer_documents_screen.dart';
import 'screens/customer_projects_screen.dart';
import 'screens/customer_tickets_screen.dart';

class CustomerPortalShell extends StatefulWidget {
  const CustomerPortalShell({super.key});

  @override
  State<CustomerPortalShell> createState() => _CustomerPortalShellState();
}

class _CustomerPortalShellState extends State<CustomerPortalShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;

    return BlocProvider(
      create: (_) => CustomerPortalCubit()..loadPortalData(),
      child: BlocBuilder<CustomerPortalCubit, CustomerPortalState>(
        builder: (context, state) {
          final cubit = context.read<CustomerPortalCubit>();

          Widget body;
          if (state is CustomerPortalLoading &&
              state is! CustomerPortalLoaded) {
            body = const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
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

          return Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بوابة عملاء MTI الهندسية',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    user != null
                        ? '${user.fullName} • وصول عميل معتمد'
                        : 'بوابة المتابعة المباشرة',
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),
              actions: [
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
                  tooltip: 'تسجيل الخروج',
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: () {
                    context.read<AuthCubit>().logout();
                  },
                ),
              ],
            ),
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected:
                  (idx) => setState(() => _currentIndex = idx),
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.primary.withValues(alpha: 0.2),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'الرئيسية',
                ),
                NavigationDestination(
                  icon: Icon(Icons.apartment_outlined),
                  selectedIcon: Icon(
                    Icons.apartment_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'مشاريعي',
                ),
                NavigationDestination(
                  icon: Icon(Icons.description_outlined),
                  selectedIcon: Icon(
                    Icons.description_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'المستندات',
                ),
                NavigationDestination(
                  icon: Icon(Icons.support_agent_outlined),
                  selectedIcon: Icon(
                    Icons.support_agent_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'التذاكر',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
