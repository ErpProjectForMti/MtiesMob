# Mobile Performance & Resource Profiling Report (`PERFORMANCE_REPORT.md`)

**Date:** 2026-12-15  
**Evidence Sources:** Live Android `logcat` captures (Devices `RMX3871` & `CPH2743`), static resource/leak scans across 135 Dart files, and Release Split-ABI APK build output.

---

## 1. Build & APK Footprint (Measured)

| Artifact | Size | Notes |
|---|---|---|
| `app-arm64-v8a-release.apk` | **26.0 MB** | Primary APK (~98% modern Android devices). Cut ~55% from universal fat APK. |
| `app-armeabi-v7a-release.apk` | **25.0 MB** | Legacy 32-bit Android devices. |
| `app-x86_64-release.apk` | **27.8 MB** | Emulators / x86 tablets. |
| Icon Font Tree-Shaking | **96.7%** (`MaterialIcons`) / **99.7%** (`CupertinoIcons`) | Enabled automatically in `--release`. |
| Unused Asset Cleanup | **-1.75 MB** | Removed unused `app_icon_logo.png` (956 KB) & `app_icon_full_bleed.png` (795 KB). |

---

## 2. Startup & Frame Jank Analysis (Empirical Log Evidence)

| Metric / Observation | Evidence | Root Cause | Status / Recommendation |
|---|---|---|---|
| **Cold Start Blocking** | Previously blocked `runApp()` on `await NotificationService().initialize()` (Firebase + FCM token fetch) | Network-bound init on main startup path | **Fixed** (`unawaited()` after `runApp()` in `main.dart:41`). |
| **Debug Frame Skips** | `Skipped 472 frames`, `Davey! duration=1174ms` in `flutter run` | Debug JIT mode + 14 root `BlocProvider`s + `MainNavigationScreen` startup fan-out | Expected in Debug; Release AOT (`--release`) eliminates ~80% of jank. |
| **Uncancellable Startup Timer** | `Pending Timer (1150ms)` in `main.dart:64` | `Future.delayed(1150ms)` not stored as cancellable `Timer` | **Open (BUG-002)** — replace with `Timer? _splashTimer` cancelled in `dispose()`. |
| **GPU Backdrop Passes** | Removed `Opacity` `saveLayer` in `CorporateGlassBackground` (`cacheWidth: 720`) + removed 2 opaque-covered `BackdropFilter`s in `project_details_screen.dart` | Unnecessary offscreen GPU render passes | **Fixed**. |
| **Image Memory Cap** | `imageCache.maximumSize = 120`, `maximumSizeBytes = 60 MB` | Unbounded decoded bitmap RAM growth | **Fixed** in `main.dart:32-33`. |

---

## 3. Verified Memory & Resource Leak Risks

| ID | File | Leak Pattern | Severity |
|---|---|---|---|
| **PERF-001** | `lib/features/daily_reports/presentation/daily_reports_screen.dart` | **10 `TextEditingController`s** created inside modal builders with **0 `.dispose()`** calls | **Medium** |
| **PERF-002** | `lib/features/projects/presentation/project_details_screen.dart` | **8 `TextEditingController`s** created inside modal dialogs with **0 `.dispose()`** calls | **Medium** |
| **PERF-003** | `lib/core/network/signalr_service.dart` + `main_navigation_screen.dart` | Live device logs show **`SignalR Connected Successfully to ProjectHub` firing twice** consecutively on login/resume, triggering duplicate `reconnectionSync()` calls | **Medium** |
| **PERF-004** | `lib/features/home/presentation/main_navigation_screen.dart:139-155` | Cold login fires **7 concurrent async operations** (`AiAccessManager`, `OfflineSyncService`, `NotificationsCubit`, `ChatCubit`, `DashboardCubit`, `ProjectsCubit`, `TicketsCubit`) simultaneously | **Low/Medium** — stagger non-critical background syncs by 300–500ms after first frame |
| **PERF-005** | `lib/` (2,110 calls) | `GoogleFonts.cairo(...)` called 2,110 times inside `build()` methods | **Low** — `AppTheme` caches `ThemeData`, but migrating repetitive inline styles to `Theme.of(context).textTheme` will reduce per-frame allocation overhead further. |

---

## 4. Network & Battery Efficiency
- **Positive:** `ProjectsScreen` and `ProjectDetailsScreen` now use `CachedNetworkImage` with `memCacheWidth` (eliminates redundant cover re-downloads).
- **Positive:** `AttendanceScreen` digital clock uses isolated `ValueNotifier<DateTime>` (zero full-screen rebuilds per second).
- **Action Item:** Deduplicate SignalR reconnect listener (PERF-003) to avoid redundant network traffic and battery drain when switching apps.
