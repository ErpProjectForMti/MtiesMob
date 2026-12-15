import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mti_engineering_solution/core/theme/app_colors.dart';
import 'package:mti_engineering_solution/core/widgets/mti_ui_kit.dart';
import 'package:mti_engineering_solution/features/auth/presentation/splash_screen.dart';
import 'package:mti_engineering_solution/features/home/presentation/main_navigation_screen.dart';

Widget _wrapRtl(Widget child, {required bool isDark}) {
  AppColors.isDark = isDark;
  return MaterialApp(
    theme: isDark ? ThemeData.dark() : ThemeData.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: child,
    ),
  );
}

void main() {
  group('Responsive UI/UX & Theme QA — MtiHeader & MtiAppBarTitle', () {
    final widths = [320.0, 360.0, 412.0, 768.0];
    final longTitles = [
      'الإدارة المالية والمستخلصات',
      'مركز الاعتمادات والموافقات',
      'الحضور وسجلات الدوام',
      'الهيكل التنظيمي و RACI',
    ];

    for (final w in widths) {
      for (final isDark in [false, true]) {
        testWidgets(
          'Zero overflow on ${w.toInt()}dp (${isDark ? "Dark" : "Light"}) with long Arabic AppBar titles',
          (tester) async {
            tester.view.physicalSize = Size(w, 800);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            for (final title in longTitles) {
              await tester.pumpWidget(
                _wrapRtl(
                  Scaffold(
                    appBar: AppBar(
                      toolbarHeight: 60,
                      leadingWidth: 54,
                      titleSpacing: 4,
                      leading: const MtiBackButton(),
                      title: MtiAppBarTitle(title),
                      actions: [
                        Center(
                          child: MtiHeaderIconButton(
                            icon: Icons.refresh_rounded,
                            tooltip: 'تحديث',
                            onPressed: () {},
                          ),
                        ),
                        const SizedBox(width: 6),
                        Center(
                          child: MtiHeaderIconButton(
                            icon: Icons.help_outline_rounded,
                            tooltip: 'مساعدة',
                            onPressed: () {},
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                    ),
                    body: const SizedBox.shrink(),
                  ),
                  isDark: isDark,
                ),
              );
              await tester.pump();
              expect(tester.takeException(), isNull);
              expect(find.text(title), findsOneWidget);
            }
          },
        );
      }
    }
  });

  group('Navigation — MtiBackButton Behavior', () {
    testWidgets('falls back to MainNavigationScreen.onSwitchTab(0) when root tab', (tester) async {
      int? switchedTo;
      MainNavigationScreen.onSwitchTab = (idx) => switchedTo = idx;
      addTearDown(() => MainNavigationScreen.onSwitchTab = null);

      await tester.pumpWidget(
        _wrapRtl(
          Scaffold(
            appBar: AppBar(
              leading: const MtiBackButton(),
              title: const MtiAppBarTitle('المهام والتكليفات'),
            ),
          ),
          isDark: false,
        ),
      );

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump();
      expect(switchedTo, 0);
    });

    testWidgets('pops pushed route without calling onSwitchTab', (tester) async {
      int? switchedTo;
      MainNavigationScreen.onSwitchTab = (idx) => switchedTo = idx;
      addTearDown(() => MainNavigationScreen.onSwitchTab = null);

      await tester.pumpWidget(
        _wrapRtl(
          Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        leading: const MtiBackButton(),
                        title: const MtiAppBarTitle('شاشة داخلية'),
                      ),
                    ),
                  ),
                ),
                child: const Text('فتح'),
              ),
            ),
          ),
          isDark: false,
        ),
      );

      await tester.tap(find.text('فتح'));
      await tester.pumpAndSettle();
      expect(find.text('شاشة داخلية'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('شاشة داخلية'), findsNothing);
      expect(switchedTo, isNull);
    });
  });

  group('UI States & Components — MtiEmptyState, MtiErrorState, MtiStatusBadge', () {
    testWidgets('renders Empty and Error states and fires retry callback', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        _wrapRtl(
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  MtiStatusBadge(label: 'معتمد', color: AppColors.emerald),
                  const MtiEmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'لا توجد بيانات حالياً',
                    subtitle: 'اسحب للتحديث',
                  ),
                  MtiErrorState(
                    message: 'تعذر الاتصال بالخادم',
                    onRetry: () => retried = true,
                  ),
                ],
              ),
            ),
          ),
          isDark: true,
        ),
      );

      expect(find.text('معتمد'), findsOneWidget);
      expect(find.text('لا توجد بيانات حالياً'), findsOneWidget);
      expect(find.text('تعذر الاتصال بالخادم'), findsOneWidget);

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();
      expect(retried, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('Splash Screen — MtiSplashScreen Lifecycle', () {
    testWidgets('renders MTI branding cleanly and disposes with zero pending timers', (tester) async {
      await tester.pumpWidget(
        _wrapRtl(const MtiSplashScreen(), isDark: true),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('MTI Engineering Solutions'), findsOneWidget);
      expect(find.text('منظومة المشروعات والعمليات الهندسية'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Dispose screen early to verify AnimationController cleans up cleanly
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
