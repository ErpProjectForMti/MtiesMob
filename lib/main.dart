import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/attendance/logic/attendance_cubit.dart';
import 'features/ai_assistant/logic/ai_chat_cubit.dart';
import 'features/ai_assistant/logic/knowledge_contribution_cubit.dart';
import 'features/auth/logic/auth_cubit.dart';
import 'features/auth/logic/auth_state.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/chat/logic/chat_cubit.dart';
import 'features/customer_portal/logic/customer_portal_cubit.dart';
import 'features/daily_reports/logic/daily_reports_cubit.dart';
import 'features/dashboard/logic/dashboard_cubit.dart';
import 'features/documents/logic/documents_cubit.dart';
import 'features/home/presentation/main_navigation_screen.dart';
import 'features/notifications/logic/notifications_cubit.dart';
import 'features/profile/logic/profile_cubit.dart';
import 'features/auth/presentation/app_lock_gate.dart';
import 'features/auth/services/app_lock_manager.dart';
import 'features/projects/logic/projects_cubit.dart';
import 'features/tasks/logic/tasks_cubit.dart';
import 'features/tickets/logic/tickets_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize notifications and Firebase messaging
  await NotificationService().initialize();

  // Initialize App Lock Lifecycle Manager
  AppLockManager().initialize();

  // Load saved appearance preference (Light by default, supports Dark & System)
  final initialThemeMode = await ThemeCubit.loadSavedMode();

  runApp(MtiEngineeringApp(initialThemeMode: initialThemeMode));
}

class MtiEngineeringApp extends StatefulWidget {
  final ThemeMode initialThemeMode;
  const MtiEngineeringApp({
    super.key,
    this.initialThemeMode = ThemeMode.system,
  });

  @override
  State<MtiEngineeringApp> createState() => _MtiEngineeringAppState();
}

class _MtiEngineeringAppState extends State<MtiEngineeringApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // Re-evaluate AppColors.isDark when ThemeMode.system is active
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(
          create: (_) => ThemeCubit(widget.initialThemeMode),
        ),
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()..checkAuth()),
        BlocProvider<DashboardCubit>(create: (_) => DashboardCubit()),
        BlocProvider<ProjectsCubit>(create: (_) => ProjectsCubit()),
        BlocProvider<TasksCubit>(create: (_) => TasksCubit()),
        BlocProvider<DailyReportsCubit>(create: (_) => DailyReportsCubit()),
        BlocProvider<ChatCubit>(create: (_) => ChatCubit()),
        BlocProvider<DocumentsCubit>(create: (_) => DocumentsCubit()),
        BlocProvider<NotificationsCubit>(create: (_) => NotificationsCubit()),
        BlocProvider<AttendanceCubit>(create: (_) => AttendanceCubit()),
        BlocProvider<ProfileCubit>(create: (_) => ProfileCubit()),
        BlocProvider<CustomerPortalCubit>(create: (_) => CustomerPortalCubit()),
        BlocProvider<TicketsCubit>(create: (_) => TicketsCubit()..loadTickets()),
        BlocProvider<AiChatCubit>(create: (_) => AiChatCubit()),
        BlocProvider<KnowledgeContributionCubit>(
          create: (_) => KnowledgeContributionCubit(),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          final platformBrightness =
              WidgetsBinding.instance.platformDispatcher.platformBrightness;
          final resolvedIsDark =
              themeMode == ThemeMode.dark ||
              (themeMode == ThemeMode.system &&
                  platformBrightness == Brightness.dark);
          AppColors.isDark = resolvedIsDark;

          return MaterialApp(
            navigatorKey: NotificationService.navigatorKey,
            title: 'MTIES',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            locale: const Locale('ar', 'EG'),
            supportedLocales: const [Locale('ar', 'EG'), Locale('en', 'US')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: KeyedSubtree(
              key: ValueKey<bool>(resolvedIsDark),
              child: BlocBuilder<AuthCubit, AuthState>(
                builder: (context, state) {
                  if (state is Authenticated) {
                    return const AppLockGate(
                      child: MainNavigationScreen(),
                    );
                  }
                  if (state is AuthInitial) {
                    return Scaffold(
                      backgroundColor: AppColors.background,
                      body: const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  }
                  return const LoginScreen();
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
