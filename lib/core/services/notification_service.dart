import '../network/signalr_service.dart';
import 'home_widget_service.dart';
import '../../features/home/presentation/main_navigation_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/notifications/logic/notifications_cubit.dart';
import '../../features/chat/data/chat_model.dart';
import '../../features/chat/presentation/chat_room_screen.dart';
import '../../firebase_options.dart';
import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../storage/storage_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('[BackgroundHandler] Firebase init note: $e');
  }

  debugPrint('[BackgroundHandler] Handling message: ${message.messageId}');
  debugPrint(
    '[BackgroundHandler] Notification: ${message.notification?.title} - ${message.notification?.body}',
  );
  debugPrint('[BackgroundHandler] Data: ${message.data}');

  final rawBadge = message.data['badge'] ?? message.data['unreadCount'];
  if (rawBadge != null) {
    final count = int.tryParse(rawBadge.toString());
    if (count != null) {
      try {
        if (!kIsWeb && await AppBadgePlus.isSupported()) {
          await AppBadgePlus.updateBadge(count < 0 ? 0 : count);
          debugPrint('[BackgroundHandler] App badge updated to: $count');
        }
      } catch (e) {
        debugPrint('[BackgroundHandler] Error updating badge: $e');
      }
    }
  }

  // Wake up & refresh ALL Home Screen Widgets directly from backend API
  // WITHOUT needing the user to open the app!
  final synced = await HomeWidgetService.refreshAllFromServerInBackground();
  if (!synced) {
    final msgType =
        '${message.data['type'] ?? ''} ${message.data['entityType'] ?? ''}'
            .toLowerCase();
    if (msgType.contains('task')) {
      final taskTitle =
          message.notification?.body ??
          message.notification?.title ??
          message.data['title']?.toString() ??
          'مهمة ميدانية جديدة';
      await HomeWidgetService.notifyTaskFromPush(taskTitle);
    }
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isFirebaseInitialized = false;
  String? _fcmToken;
  Map<String, dynamic>? _pendingNotificationData;
  Timer? _retryTimer;
  int _retryCount = 0;

  // Deduplication cache for preventing duplicate notification alerts
  final Set<String> _recentNotificationKeys = {};
  String? _lastRegisteredFcmToken;
  DateTime? _lastRegistrationTime;

  String? get fcmToken => _fcmToken;
  bool get isFirebaseInitialized => _isFirebaseInitialized;

  /// Check if an incoming FCM notification was already handled recently (within 8 seconds)
  bool _isDuplicateNotification(RemoteMessage message) {
    final messageId = message.messageId;
    final title =
        message.notification?.title ?? message.data['title']?.toString() ?? '';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    final entityId =
        message.data['entityId']?.toString() ??
        message.data['id']?.toString() ??
        '';

    final key =
        (messageId != null && messageId.isNotEmpty)
            ? messageId
            : '${title}_${body}_$entityId';

    if (_recentNotificationKeys.contains(key)) {
      debugPrint(
        '[NotificationService] Suppressing duplicate notification: $key',
      );
      return true;
    }

    _recentNotificationKeys.add(key);
    Timer(const Duration(seconds: 8), () {
      _recentNotificationKeys.remove(key);
    });
    return false;
  }

  // Channel IDs matching backend specification
  static const String channelId = 'mti_notifications';
  static const String channelName = 'MTI Engineering Notifications';
  static const String channelDesc = 'MTI Real-Time Site & Task Notifications';

  Future<void> initialize() async {
    // 1. Initialize Local Notifications
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          debugPrint('Local Notification tapped: ${response.payload}');
          if (response.payload != null && response.payload!.isNotEmpty) {
            try {
              final data =
                  jsonDecode(response.payload!) as Map<String, dynamic>;
              handleNotificationNavigation(data);
            } catch (_) {}
          }
        },
      );

      // Create primary high-importance notification channel for Android
      const androidChannel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      final androidPlugin =
          _localNotifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      await androidPlugin?.createNotificationChannel(androidChannel);
      await androidPlugin?.requestNotificationsPermission();

      // Also create legacy channel for backward compatibility
      const legacyChannel = AndroidNotificationChannel(
        'mti_engineering_channel',
        'MTI Notifications',
        description: 'MTI Engineering Solutions Real-Time Notifications',
        importance: Importance.high,
      );
      await androidPlugin?.createNotificationChannel(legacyChannel);

      // Check if local notification launched the app
      final details =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (details != null &&
          details.didNotificationLaunchApp &&
          details.notificationResponse?.payload != null) {
        try {
          final data =
              jsonDecode(details.notificationResponse!.payload!)
                  as Map<String, dynamic>;
          handleNotificationNavigation(data);
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Local Notifications init error: $e');
    }

    // 2. Initialize Firebase Messaging gracefully
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _isFirebaseInitialized = true;
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }

      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint(
        '[NotificationService] FCM Authorization status: ${settings.authorizationStatus}',
      );

      // Enable foreground notification presentation on iOS
      try {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
        debugPrint(
          '[NotificationService] iOS Foreground Notification presentation options configured.',
        );
      } catch (e) {
        debugPrint(
          '[NotificationService] Error setting foreground presentation options: $e',
        );
      }

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        _fcmToken = await _obtainFcmToken(messaging);
        if (_fcmToken != null && _fcmToken!.isNotEmpty) {
          registerDeviceWithBackend();
        }

        // Listen for foreground FCM messages
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          if (_isDuplicateNotification(message)) return;

          debugPrint('Foreground FCM message: ${message.notification?.title}');
          final entityType =
              message.data['entityType']?.toString() ??
              message.data['type']?.toString() ??
              '';
          SignalRService().notifyLocalRealtimeEvent(entityType, message.data);

          // Keep Home Screen Widgets synced immediately on any incoming push
          unawaited(HomeWidgetService.refreshAllFromServerInBackground());

          // Update app launcher badge directly from the payload without extra HTTP calls
          final rawBadge = message.data['badge'] ?? message.data['unreadCount'];
          if (rawBadge != null) {
            final count = int.tryParse(rawBadge.toString());
            if (count != null) {
              updateAppBadge(count);
            }
          }

          // On iOS, when setForegroundNotificationPresentationOptions(alert: true) is enabled,
          // Apple's UNNotificationCenter ALREADY presents the remote alert banner natively.
          // Calling showNotification() here on iOS produces a duplicate (or triplicate) alert!
          // We only call showNotification() on iOS if message.notification is null (data payload only).
          final isIos = defaultTargetPlatform == TargetPlatform.iOS;
          final alreadyPresentedByIos = isIos && message.notification != null;

          if (!alreadyPresentedByIos) {
            showNotification(
              id: message.hashCode,
              title:
                  message.notification?.title ??
                  message.data['title'] ??
                  'إشعار MTI',
              body: message.notification?.body ?? message.data['body'] ?? '',
              payload: jsonEncode(message.data),
            );
          }
        });

        // Listen for token refresh and register with backend automatically
        // ignore: deprecated_member_use
        messaging.onTokenRefresh.listen((newToken) {
          debugPrint(
            '[NotificationService] FCM Token Refreshed / Generated: $newToken',
          );
          _fcmToken = newToken;
          registerDeviceWithBackend();
        });

        // App opened from background by tapping notification
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          debugPrint('User opened app from notification: ${message.data}');
          handleNotificationNavigation(message.data);
        });

        // App launched from terminated state by tapping notification
        messaging.getInitialMessage().then((RemoteMessage? message) {
          if (message != null) {
            debugPrint(
              'App launched from terminated state via notification: ${message.data}',
            );
            handleNotificationNavigation(message.data);
          }
        });
      }
    } catch (e) {
      debugPrint(
        'Firebase initialization skipped or not configured for current platform: $e',
      );
    }

    // 3. Listen for Real-Time in-app Ticket & Generic Notifications from SignalR Hub
    _setupSignalRNotificationListeners();
  }

  void _setupSignalRNotificationListeners() {
    SignalRService().onTicketUpdated.listen((data) async {
      try {
        final storage = StorageService();
        final user = await storage.getUser();
        final isCustomer =
            user?['isCustomerUser'] == true ||
            user?['isCustomer'] == true ||
            (user?['roles'] is List &&
                (user!['roles'] as List).any(
                  (r) => r.toString().toLowerCase().contains('customer'),
                ));
        if (isCustomer) return;

        final eventType = data['eventType']?.toString().toLowerCase() ?? '';
        if (eventType == 'ticketcreated' ||
            eventType == 'customerticketcreated' ||
            eventType.contains('create')) {
          final ticketMap =
              (data['ticket'] is Map)
                  ? Map<String, dynamic>.from(data['ticket'] as Map)
                  : data;

          final ticketId = ticketMap['id']?.toString() ?? '';
          final ticketNum =
              ticketMap['ticketNumber']?.toString() ?? 'تذكرة جديدة';
          final subject =
              ticketMap['subject']?.toString() ??
              ticketMap['title']?.toString() ??
              '';
          final projectName = ticketMap['projectName']?.toString() ?? '';

          final title = '🎫 تذكرة دعم فني جديدة ($ticketNum)';
          final body =
              projectName.isNotEmpty ? '$projectName • $subject' : subject;

          final key = 'ticket_${ticketId}_$ticketNum';
          if (_recentNotificationKeys.contains(key)) return;
          _recentNotificationKeys.add(key);
          Timer(
            const Duration(seconds: 10),
            () => _recentNotificationKeys.remove(key),
          );

          await showNotification(
            id:
                ticketId.hashCode != 0
                    ? ticketId.hashCode
                    : DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: title,
            body: body.isNotEmpty ? body : 'تم استلام تذكرة دعم جديدة لمشروعك',
            payload: jsonEncode({
              'type': 'ticket',
              'entityType': 'ticket',
              'deepLink': '/tickets',
              'id': ticketId,
              ...ticketMap,
            }),
          );
        }
      } catch (e) {
        debugPrint('[NotificationService] Error handling SignalR ticket: $e');
      }
    });

    SignalRService().onNotificationCreated.listen((notif) async {
      try {
        final notifId = notif['id']?.toString() ?? '';
        final title = notif['title']?.toString() ?? 'إشعار MTI';
        final body =
            notif['body']?.toString() ?? notif['message']?.toString() ?? '';

        final key = 'notif_${notifId}_$title';
        if (_recentNotificationKeys.contains(key)) return;
        _recentNotificationKeys.add(key);
        Timer(
          const Duration(seconds: 10),
          () => _recentNotificationKeys.remove(key),
        );

        await showNotification(
          id:
              notifId.hashCode != 0
                  ? notifId.hashCode
                  : DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title: title,
          body: body,
          payload: jsonEncode(notif),
        );
      } catch (e) {
        debugPrint('[NotificationService] Error handling SignalR notif: $e');
      }
    });
  }

  Map<String, dynamic> _extractNotificationData(Map<String, dynamic> rawData) {
    final result = Map<String, dynamic>.from(rawData);
    if (result.containsKey('payload')) {
      final payloadVal = result['payload'];
      if (payloadVal is String && payloadVal.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(payloadVal);
          if (decoded is Map<String, dynamic>) {
            result.addAll(decoded);
          }
        } catch (e) {
          debugPrint('Error decoding notification payload: $e');
        }
      } else if (payloadVal is Map) {
        result.addAll(Map<String, dynamic>.from(payloadVal));
      }
    }
    return result;
  }

  void checkPendingNotification() {
    if (_pendingNotificationData != null) {
      final data = _pendingNotificationData!;
      _pendingNotificationData = null;
      _retryTimer?.cancel();
      _retryTimer = null;
      debugPrint('Executing pending notification navigation: $data');
      handleNotificationNavigation(data);
    }
  }

  void _scheduleContextRetry() {
    _retryTimer?.cancel();
    _retryCount = 0;
    _retryTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      _retryCount++;
      if (_pendingNotificationData == null || _retryCount > 20) {
        timer.cancel();
        _retryTimer = null;
        return;
      }
      if (navigatorKey.currentContext != null) {
        timer.cancel();
        _retryTimer = null;
        checkPendingNotification();
      }
    });
  }

  void handleNotificationNavigation(Map<String, dynamic> rawData) {
    final data = _extractNotificationData(rawData);
    debugPrint('Navigating for resolved notification data: $data');

    final context = navigatorKey.currentContext;
    if (context == null) {
      debugPrint(
        'Navigator context is currently null. Caching notification data.',
      );
      _pendingNotificationData = data;
      _scheduleContextRetry();
      return;
    }

    try {
      context.read<NotificationsCubit>().loadNotifications(silent: true);
    } catch (_) {}

    final conversationId =
        data['conversationId']?.toString() ??
        data['chatId']?.toString() ??
        data['id']?.toString();

    final type = data['type']?.toString().toLowerCase();
    final isChat =
        (type == 'chatmessage' || type == 'chat' || type == 'message') ||
        (conversationId != null &&
            conversationId.isNotEmpty &&
            type != 'task' &&
            type != 'report');

    if (isChat && conversationId != null && conversationId.isNotEmpty) {
      final senderName =
          data['senderName']?.toString() ??
          data['title']?.toString() ??
          'محادثة هندسية';

      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (_) => ChatRoomScreen(
                conversation: ConversationModel(
                  id: conversationId,
                  title: senderName,
                ),
              ),
        ),
      );
    } else {
      // Deep routing using standard deepLink and entityType from backend
      final deepLink = (data['deepLink']?.toString() ?? '').toLowerCase();
      final rawType = (data['type']?.toString() ?? '').toLowerCase();
      final entityType = (data['entityType']?.toString() ?? '').toLowerCase();

      if (deepLink.startsWith('/tickets') ||
          rawType.contains('ticket') ||
          entityType.contains('ticket')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(16); // Tickets
      } else if (deepLink.startsWith('/daily-reports') ||
          rawType.contains('report') ||
          entityType.contains('dailyreport')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        if (rawType.contains('approval') || entityType.contains('approval')) {
          MainNavigationScreen.onSwitchTab?.call(2); // Approvals Hub
        } else {
          MainNavigationScreen.onSwitchTab?.call(5); // Daily Reports
        }
      } else if (deepLink.startsWith('/attendance') ||
          rawType.contains('attend') ||
          entityType.contains('attendance')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(17); // Attendance & Timesheets
      } else if (deepLink.startsWith('/tasks') ||
          rawType.contains('task') ||
          entityType.contains('task')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(6); // Tasks
      } else if (deepLink.startsWith('/projects') ||
          rawType.contains('project') ||
          entityType.contains('project')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(3); // Projects
      } else if (deepLink.startsWith('/documents') ||
          rawType.contains('doc') ||
          entityType.contains('doc') ||
          rawType.contains('drawing')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(8); // Documents
      } else if (rawType.contains('approval') ||
          entityType.contains('approval')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(2); // Approvals Hub
      } else if (rawType.contains('notif') || entityType.contains('notif')) {
        Navigator.popUntil(context, (route) => route.isFirst);
        MainNavigationScreen.onSwitchTab?.call(12); // Notifications
      }
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      showWhen: true,
      when: DateTime.now().millisecondsSinceEpoch,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      if (!kIsWeb) {
        await _localNotifications.show(
          id,
          title,
          body,
          details,
          payload: payload,
        );
      }
    } catch (e) {
      debugPrint('Error showing local notification: $e');
    }
  }

  /// Resolve APNs token on iOS first, then query FCM token
  Future<String?> _obtainFcmToken(FirebaseMessaging messaging) async {
    // 1. On iOS, wait for Apple APNs token to be set by iOS system
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      String? apnsToken;
      int attempts = 0;
      while (apnsToken == null && attempts < 10) {
        try {
          apnsToken = await messaging.getAPNSToken();
          if (apnsToken != null) {
            debugPrint(
              '[NotificationService] iOS APNs Token obtained: $apnsToken',
            );
            break;
          }
        } catch (e) {
          debugPrint('[NotificationService] Error querying APNs token: $e');
        }
        attempts++;
        debugPrint(
          '[NotificationService] Waiting for APNs token... attempt $attempts/10',
        );
        await Future<void>.delayed(const Duration(milliseconds: 1000));
      }

      if (apnsToken == null) {
        debugPrint(
          '[NotificationService] APNs token not yet available. Will register via onTokenRefresh once APNs completes.',
        );
      }
    }

    // 2. Fetch FCM token
    try {
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (kDebugMode && token != null) {
        final suffix =
            token.length > 8 ? token.substring(token.length - 8) : '***';
        debugPrint('[NotificationService] FCM Token Obtained (***$suffix)');
      }
      return token;
    } catch (e) {
      debugPrint('[NotificationService] Error obtaining FCM token: $e');
      return null;
    }
  }

  /// Diagnostic report for troubleshooting iOS / Android notifications
  Future<Map<String, dynamic>> getPushDiagnostics() async {
    String? apnsToken;
    AuthorizationStatus? authStatus;

    if (_isFirebaseInitialized) {
      try {
        final settings =
            await FirebaseMessaging.instance.getNotificationSettings();
        authStatus = settings.authorizationStatus;
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          apnsToken = await FirebaseMessaging.instance.getAPNSToken();
        }
      } catch (_) {}
    }

    return {
      'platform': defaultTargetPlatform.name,
      'isFirebaseInitialized': _isFirebaseInitialized,
      'authorizationStatus': authStatus?.name ?? 'unknown',
      'hasFcmToken': _fcmToken != null && _fcmToken!.isNotEmpty,
      'fcmToken': _fcmToken,
      'apnsToken': apnsToken,
      'isIos': defaultTargetPlatform == TargetPlatform.iOS,
    };
  }

  /// Update application icon badge on the device home screen (iOS & supported Android launchers)
  Future<void> updateAppBadge(int count) async {
    try {
      if (kIsWeb) return;
      final supported = await AppBadgePlus.isSupported();
      if (supported) {
        final badgeNumber = count < 0 ? 0 : count;
        await AppBadgePlus.updateBadge(badgeNumber);
        debugPrint(
          '[NotificationService] App badge successfully updated to: $badgeNumber',
        );
      }
    } catch (e) {
      debugPrint('[NotificationService] Failed to update app badge: $e');
    }
  }

  /// Remove launcher icon badge completely
  Future<void> clearAppBadge() async {
    await updateAppBadge(0);
  }

  /// Register device FCM token with backend: POST /api/notifications/devices
  Future<void> registerDeviceWithBackend({bool force = false}) async {
    try {
      if ((_fcmToken == null || _fcmToken!.isEmpty) && _isFirebaseInitialized) {
        _fcmToken = await _obtainFcmToken(FirebaseMessaging.instance);
      }

      final token = _fcmToken;
      if (token == null || token.isEmpty) {
        debugPrint('[NotificationService] No FCM token available to register.');
        return;
      }

      // Defer registration if user is not authenticated yet
      final accessToken = await StorageService().getAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        debugPrint(
          'Device token obtained, but user not logged in yet. Registration deferred until login.',
        );
        return;
      }

      // Avoid duplicate registrations with identical token within 10 minutes unless forced
      if (!force &&
          _lastRegisteredFcmToken == token &&
          _lastRegistrationTime != null &&
          DateTime.now().difference(_lastRegistrationTime!).inMinutes < 10) {
        debugPrint(
          '[NotificationService] Device token already registered recently. Skipping duplicate request.',
        );
        return;
      }

      String platformName = 'Android';
      if (kIsWeb) {
        platformName = 'Web';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        platformName = 'iOS';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        platformName = 'Android';
      }

      final dio = DioClient().dio;
      final response = await dio.post(
        ApiConstants.notificationDevices,
        data: {
          'deviceToken': token,
          'platform': platformName,
          'deviceName': 'MTIES App (${defaultTargetPlatform.name})',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _lastRegisteredFcmToken = token;
        _lastRegistrationTime = DateTime.now();
        debugPrint(
          'Device token registered with backend successfully: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('Failed to register device token with backend: $e');
    }
  }

  /// Unregister device FCM token on logout: DELETE /api/notifications/devices/{deviceToken}
  Future<void> unregisterDeviceFromBackend() async {
    try {
      final token = _fcmToken;
      if (token == null || token.isEmpty) return;

      final accessToken = await StorageService().getAccessToken();
      if (accessToken == null || accessToken.isEmpty) return;

      final dio = DioClient().dio;
      await dio.delete('${ApiConstants.notificationDevices}/$token');
      debugPrint('Device token unregistered from backend.');
    } catch (e) {
      debugPrint('Failed to unregister device token: $e');
    } finally {
      _lastRegisteredFcmToken = null;
      _lastRegistrationTime = null;
    }
  }

  /// Send immediate Test Push Notification from Backend: POST /api/notifications/test-push
  Future<bool> sendTestPush({
    String title = 'اختبار الإشعارات - MTI',
    String body =
        'تم توصيل إشعارات Firebase Cloud Messaging (FCM) بنجاح مع تطبيق المهندس! 🚀',
  }) async {
    try {
      if ((_fcmToken == null || _fcmToken!.isEmpty) && _isFirebaseInitialized) {
        _fcmToken = await _obtainFcmToken(FirebaseMessaging.instance);
      }
      if (_fcmToken == null || _fcmToken!.isEmpty) {
        debugPrint(
          '[NotificationService] Cannot send test push: FCM token is null.',
        );
        return false;
      }

      final dio = DioClient().dio;
      final response = await dio.post(
        ApiConstants.notificationTestPush,
        data: {'deviceToken': _fcmToken, 'title': title, 'body': body},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Failed to send test push: $e');
      return false;
    }
  }
}
