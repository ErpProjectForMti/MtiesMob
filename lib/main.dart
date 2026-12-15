import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/services/home_widget_service.dart';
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
import 'features/auth/presentation/splash_screen.dart';
import 'features/chat/logic/chat_cubit.dart';
import 'features/customer_portal/logic/customer_portal_cubit.dart';
import 'features/daily_reports/logic/daily_reports_cubit.dart';
import 'features/dashboard/logic/dashboard_cubit.dart';
import 'features/documents/logic/documents_cubit.dart';
import 'features/home/presentation/main_navigation_screen.dart';
import 'features/notifications/logic/notifications_cubit.dart';
import 'features/profile/logic/profile_cubit.dart';
import 'features/projects/logic/projects_cubit.dart';
import 'features/tasks/logic/tasks_cubit.dart';
import 'features/tickets/logic/tickets_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded image cache lean on mobile RAM
  PaintingBinding.instance.imageCache.maximumSize = 120;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 60 << 20;

  // Register FCM background handler immediately at top-level startup
  // so Android/iOS persist the Dart callback handle even if the app is closed quickly.
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  // Load saved appearance preference (System by default, supports Light & Dark)
  final initialThemeMode = await ThemeCubit.loadSavedMode();

  // Launch UI immediately without blocking on Firebase/FCM network initialization
  runApp(MtiEngineeringApp(initialThemeMode: initialThemeMode));

  // Initialize notifications, Firebase messaging, and headless Home Widget sync
  unawaited(NotificationService().initialize());
  unawaited(HomeWidgetService.registerBackgroundCallback());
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
  bool _splashMinElapsed = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _splashTimer = Timer(const Duration(milliseconds: 1150), () {
      if (mounted) setState(() => _splashMinElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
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
            onGenerateRoute: (settings) {
              // Deep-link URIs from Home Screen Widgets (e.g. /?tab=6, /?action=create_report)
              // are handled directly by HomeWidgetService in MainNavigationScreen.
              return null;
            },
            onUnknownRoute: (_) => PageRouteBuilder(
              transitionDuration: Duration.zero,
              pageBuilder: (ctx, __, ___) => BlocBuilder<AuthCubit, AuthState>(
                builder: (_, authState) => authState is Authenticated
                    ? const MainNavigationScreen()
                    : const LoginScreen(),
              ),
            ),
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
              child: BlocConsumer<AuthCubit, AuthState>(
                listener: (context, state) {
                  if (state is Authenticated) {
                    // Pop any stray deep-link route so root MainNavigationScreen is visible
                    NotificationService.navigatorKey.currentState
                        ?.popUntil((route) => route.isFirst);
                  } else if (state is Unauthenticated) {
                    // Clear all user-scoped cubit caches so switching accounts
                    // (e.g. Admin -> Engineer) never leaks previous user's data.
                    context.read<ProjectsCubit>().reset();
                    context.read<TasksCubit>().reset();
                    context.read<DailyReportsCubit>().reset();
                    context.read<DashboardCubit>().reset();
                    context.read<DocumentsCubit>().reset();
                    context.read<NotificationsCubit>().reset();
                    context.read<AttendanceCubit>().reset();
                    context.read<ProfileCubit>().reset();
                    HomeWidgetService.clearAll();
                    NotificationService.navigatorKey.currentState
                        ?.popUntil((route) => route.isFirst);
                  }
                },
                builder: (context, state) {
                  final Widget target;
                  if (!_splashMinElapsed || state is AuthInitial) {
                    target = const MtiSplashScreen(key: ValueKey('splash'));
                  } else if (state is Authenticated) {
                    target = const MainNavigationScreen(key: ValueKey('home'));
                  } else {
                    target = const LoginScreen(key: ValueKey('login'));
                  }
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: target,
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
