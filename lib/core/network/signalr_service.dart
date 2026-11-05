import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/ihub_protocol.dart';
import 'package:signalr_netcore/signalr_client.dart';
import '../constants/api_constants.dart';
import '../storage/storage_service.dart';

class SignalRService {
  static final SignalRService _instance = SignalRService._internal();
  factory SignalRService() => _instance;
  SignalRService._internal();

  HubConnection? _hubConnection;
  final StorageService _storage = StorageService();
  Timer? _autoReconnectTimer;
  Future<String?> Function()? _customTokenProvider;
  String? _customBaseUrl;

  String? _currentJoinedConversationId;
  String? _currentJoinedProjectId;
  String? _currentJoinedSiteId;
  String? _currentJoinedTicketId;

  // Deduplication cache for unified event payloads
  final Set<String> _processedEventIds = {};

  bool _isDuplicateEvent(Map<String, dynamic> data) {
    final eventId = data['eventId']?.toString();
    if (eventId != null && eventId.isNotEmpty) {
      if (_processedEventIds.contains(eventId)) return true;
      if (_processedEventIds.length > 500) {
        _processedEventIds.remove(_processedEventIds.first);
      }
      _processedEventIds.add(eventId);
    }
    return false;
  }

  // Stream Controllers for UI
  final _messageReceivedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _messageUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _messageDeletedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _messageDeliveredController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _typingStartedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _typingStoppedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _messageReadController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _userStatusController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _notificationCreatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _taskUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _projectUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _reportUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _attendancePunchedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _attendanceSheetController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _ticketUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _profileUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _aiMessageStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _aiQuotaController = StreamController<Map<String, dynamic>>.broadcast();
  final _aiImageGeneratingController = StreamController<Map<String, dynamic>>.broadcast();
  final _aiKnowledgeController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _realtimeSyncController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _conversationCreatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _conversationUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _connectionStateController = StreamController<bool>.broadcast();

  // Streams exposed to UI & Cubits
  Stream<Map<String, dynamic>> get onMessageReceived =>
      _messageReceivedController.stream;
  Stream<Map<String, dynamic>> get onConversationCreated =>
      _conversationCreatedController.stream;
  Stream<Map<String, dynamic>> get onConversationUpdated =>
      _conversationUpdatedController.stream;
  Stream<Map<String, dynamic>> get onMessageUpdated =>
      _messageUpdatedController.stream;
  Stream<Map<String, dynamic>> get onMessageDeleted =>
      _messageDeletedController.stream;
  Stream<Map<String, dynamic>> get onMessageDelivered =>
      _messageDeliveredController.stream;
  Stream<Map<String, dynamic>> get onTypingStarted =>
      _typingStartedController.stream;
  Stream<Map<String, dynamic>> get onTypingStopped =>
      _typingStoppedController.stream;
  Stream<Map<String, dynamic>> get onMessageRead =>
      _messageReadController.stream;
  Stream<Map<String, dynamic>> get onUserStatus => _userStatusController.stream;
  Stream<Map<String, dynamic>> get onNotificationCreated =>
      _notificationCreatedController.stream;
  Stream<Map<String, dynamic>> get onTaskUpdated =>
      _taskUpdatedController.stream;
  Stream<Map<String, dynamic>> get onProjectUpdated =>
      _projectUpdatedController.stream;
  Stream<Map<String, dynamic>> get onReportUpdated =>
      _reportUpdatedController.stream;
  Stream<Map<String, dynamic>> get onAttendancePunched =>
      _attendancePunchedController.stream;
  Stream<Map<String, dynamic>> get onAttendanceSheet =>
      _attendanceSheetController.stream;
  Stream<Map<String, dynamic>> get onTicketUpdated =>
      _ticketUpdatedController.stream;
  Stream<Map<String, dynamic>> get onProfileUpdated =>
      _profileUpdatedController.stream;
  Stream<Map<String, dynamic>> get onAiMessage =>
      _aiMessageStreamController.stream;
  Stream<Map<String, dynamic>> get onAiQuota => _aiQuotaController.stream;
  Stream<Map<String, dynamic>> get onAiImageGenerating => _aiImageGeneratingController.stream;
  Stream<Map<String, dynamic>> get onAiKnowledge =>
      _aiKnowledgeController.stream;
  Stream<Map<String, dynamic>> get onRealtimeSync =>
      _realtimeSyncController.stream;
  Stream<bool> get onConnectionStateChanged =>
      _connectionStateController.stream;

  // Aliases matching backend handover contract (MtiRealtimeService)
  Stream<Map<String, dynamic>> get dailyReportStream =>
      _reportUpdatedController.stream;
  Stream<Map<String, dynamic>> get ticketStream =>
      _ticketUpdatedController.stream;
  Stream<Map<String, dynamic>> get aiChunkStream =>
      _aiMessageStreamController.stream;
  Stream<Map<String, dynamic>> get notificationStream =>
      _notificationCreatedController.stream;

  bool get isConnected => _hubConnection?.state == HubConnectionState.Connected;

  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final dio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      final response = await dio.post(
        ApiConstants.refreshToken,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data =
            response.data is Map
                ? (response.data['data'] ?? response.data)
                : null;
        final newAccessToken = data?['accessToken']?.toString();
        final newRefreshToken = data?['refreshToken']?.toString();
        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          await _storage.saveAccessToken(newAccessToken);
          if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
            await _storage.saveRefreshToken(newRefreshToken);
          }
          return true;
        }
      }
    } catch (e) {
      debugPrint('[SignalRService] Token refresh failed: $e');
    }
    return false;
  }

  void _scheduleReconnect() {
    _autoReconnectTimer?.cancel();
    _autoReconnectTimer = Timer(const Duration(seconds: 12), () async {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty && !isConnected) {
        debugPrint('[SignalRService] Auto-reconnect triggered...');
        await connect();
      }
    });
  }

  /// تهيئة وبدء الاتصال مع السيرفر بحسب دليل التسليم الفني (MtiRealtimeService)
  Future<void> initRealtimeConnection({
    String baseUrl = ApiConstants.baseUrl,
    Future<String?> Function()? tokenProvider,
  }) async {
    _customBaseUrl = baseUrl;
    if (tokenProvider != null) {
      _customTokenProvider = tokenProvider;
    }
    await connect();
  }

  Future<void> connect({bool isRetry = false}) async {
    _autoReconnectTimer?.cancel();

    if (isConnected || _hubConnection?.state == HubConnectionState.Connecting) {
      return;
    }

    try {
      final token =
          _customTokenProvider != null
              ? await _customTokenProvider!()
              : await _storage.getAccessToken();
      if (token == null || token.isEmpty) return;

      // Dispose stale disconnected instance
      if (_hubConnection != null &&
          _hubConnection!.state == HubConnectionState.Disconnected) {
        try {
          await _hubConnection?.stop();
        } catch (_) {}
        _hubConnection = null;
      }

      final headers =
          MessageHeaders()..setHeaderValue('Authorization', 'Bearer $token');

      final hubUrl =
          _customBaseUrl != null
              ? '${_customBaseUrl!.replaceAll(RegExp(r"/+$"), "")}/hubs/project'
              : ApiConstants.signalRHubUrl;

      _hubConnection =
          HubConnectionBuilder()
              .withUrl(
                hubUrl,
                options: HttpConnectionOptions(
                  accessTokenFactory: () async {
                    if (_customTokenProvider != null) {
                      final t = await _customTokenProvider!();
                      return t ?? '';
                    }
                    return (await _storage.getAccessToken()) ?? token;
                  },
                  headers: headers,
                  skipNegotiation: false,
                  requestTimeout: 15000,
                ),
              )
              .withAutomaticReconnect(retryDelays: [2000, 5000, 10000, 20000])
              .build();

      _setupHandlers();

      _hubConnection?.onreconnecting(({error}) {
        debugPrint('SignalR Reconnecting: $error');
        _connectionStateController.add(false);
      });

      _hubConnection?.onreconnected(({connectionId}) async {
        debugPrint('SignalR Reconnected: $connectionId');
        _connectionStateController.add(true);

        // Rejoin active groups after reconnect
        final cId = _currentJoinedConversationId;
        if (cId != null && cId.isNotEmpty) {
          try {
            await _hubConnection?.invoke('JoinConversation', args: [cId]);
            debugPrint('SignalR Re-joined conversation: $cId');
          } catch (e) {
            debugPrint('SignalR Re-join conversation error: $e');
          }
        }
        final pId = _currentJoinedProjectId;
        if (pId != null && pId.isNotEmpty) {
          try {
            await _hubConnection?.invoke('JoinProject', args: [pId]);
          } catch (_) {}
        }
        final sId = _currentJoinedSiteId;
        if (sId != null && sId.isNotEmpty) {
          try {
            await _hubConnection?.invoke('JoinSiteGroup', args: [sId]);
          } catch (_) {
            try {
              await _hubConnection?.invoke('JoinSite', args: [sId]);
            } catch (_) {}
          }
        }
        final tId = _currentJoinedTicketId;
        if (tId != null && tId.isNotEmpty) {
          try {
            await _hubConnection?.invoke('JoinTicketGroup', args: [tId]);
          } catch (_) {}
        }
      });

      _hubConnection?.onclose(({error}) {
        debugPrint('SignalR Closed: $error');
        _connectionStateController.add(false);
        _scheduleReconnect();
      });

      await _hubConnection?.start();
      debugPrint('SignalR Connected Successfully to ProjectHub');
      _connectionStateController.add(true);
    } catch (e) {
      debugPrint('SignalR Connection Error: $e');
      _connectionStateController.add(false);

      final errStr = e.toString().toLowerCase();
      if (!isRetry &&
          (errStr.contains('401') || errStr.contains('unauthorized'))) {
        debugPrint(
          '[SignalRService] 401 Unauthorized detected, refreshing token and retrying...',
        );
        final refreshed = await _refreshToken();
        if (refreshed) {
          return connect(isRetry: true);
        }
      } else {
        _scheduleReconnect();
      }
    }
  }

  Future<void> reconnect() async {
    _autoReconnectTimer?.cancel();
    if (_hubConnection != null) {
      try {
        await _hubConnection?.stop();
      } catch (_) {}
      _hubConnection = null;
    }
    await connect();
  }

  Map<String, dynamic> _safeMap(dynamic arg) {
    if (arg is Map) {
      return Map<String, dynamic>.from(arg);
    }
    if (arg is List && arg.isNotEmpty && arg[0] is Map) {
      return Map<String, dynamic>.from(arg[0] as Map);
    }
    return {};
  }

  void _setupHandlers() {
    if (_hubConnection == null) return;

    void handleMessage(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _messageReceivedController.add(data);
          _realtimeSyncController.add({'type': 'message', ...data});
        }
      }
    }

    void handleTypingStart(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _typingStartedController.add(data);
        }
      }
    }

    void handleTypingStop(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _typingStoppedController.add(data);
        }
      }
    }

    void handleUserTyping(List<dynamic>? arguments) {
      if (arguments == null || arguments.isEmpty) return;
      if (arguments[0] is Map) {
        final data = _safeMap(arguments[0]);
        final isTyping = data['isTyping'] == true;
        if (isTyping) {
          _typingStartedController.add(data);
        } else {
          _typingStoppedController.add(data);
        }
      } else if (arguments.length >= 3) {
        final convId = arguments[0]?.toString() ?? '';
        final userId = arguments[1]?.toString() ?? '';
        final isTyping =
            arguments[2] == true || arguments[2]?.toString() == 'true';
        final payload = {
          'conversationId': convId,
          'userId': userId,
          'isTyping': isTyping,
        };
        if (isTyping) {
          _typingStartedController.add(payload);
        } else {
          _typingStoppedController.add(payload);
        }
      }
    }

    void handleMessageRead(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        if (arguments[0] is Map) {
          final data = _safeMap(arguments[0]);
          if (data.isNotEmpty) {
            _messageReadController.add(data);
          }
        } else {
          // Positional: (Guid conversationId, Guid userId, DateTime readAt)
          final convId = arguments[0]?.toString() ?? '';
          final userId = arguments.length > 1 ? arguments[1]?.toString() : null;
          final readAt = arguments.length > 2 ? arguments[2]?.toString() : null;
          _messageReadController.add({
            'conversationId': convId,
            'userId': userId,
            'readAt': readAt,
          });
        }
      }
    }

    void handleMessageUpdated(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _messageUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'message_updated', ...data});
        }
      }
    }

    void handleMessageDeleted(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        if (arguments[0] is Map) {
          final data = _safeMap(arguments[0]);
          if (data.isNotEmpty) {
            _messageDeletedController.add(data);
            _realtimeSyncController.add({'type': 'message_deleted', ...data});
          }
        } else {
          // Positional: (Guid conversationId, Guid messageId)
          final convId = arguments[0]?.toString() ?? '';
          final msgId = arguments.length > 1 ? arguments[1]?.toString() : '';
          final payload = {
            'conversationId': convId,
            'messageId': msgId,
            'id': msgId,
          };
          _messageDeletedController.add(payload);
          _realtimeSyncController.add({'type': 'message_deleted', ...payload});
        }
      }
    }

    void handleMessageDelivered(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        if (arguments[0] is Map) {
          final data = _safeMap(arguments[0]);
          if (data.isNotEmpty) {
            _messageDeliveredController.add(data);
          }
        } else {
          // Positional: (Guid messageId, Guid userId, DateTime deliveredAt)
          final msgId = arguments[0]?.toString() ?? '';
          final userId = arguments.length > 1 ? arguments[1]?.toString() : null;
          final deliveredAt = arguments.length > 2 ? arguments[2]?.toString() : null;
          _messageDeliveredController.add({
            'messageId': msgId,
            'id': msgId,
            'userId': userId,
            'deliveredAt': deliveredAt,
          });
        }
      }
    }

    void handleConversationCreated(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _conversationCreatedController.add(data);
          _realtimeSyncController.add({'type': 'conversation_created', ...data});
        }
      }
    }

    void handleConversationUpdated(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _conversationUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'conversation_updated', ...data});
        }
      }
    }

    // 1. Message Events (PascalCase & camelCase)
    _hubConnection?.on('MessageCreated', handleMessage);
    _hubConnection?.on('messageCreated', handleMessage);
    _hubConnection?.on('MessageSent', handleMessage);
    _hubConnection?.on('messageSent', handleMessage);
    _hubConnection?.on('ReceiveMessage', handleMessage);
    _hubConnection?.on('receiveMessage', handleMessage);
    _hubConnection?.on('NewMessage', handleMessage);
    _hubConnection?.on('newMessage', handleMessage);
    _hubConnection?.on('MessageUpdated', handleMessageUpdated);
    _hubConnection?.on('messageUpdated', handleMessageUpdated);
    _hubConnection?.on('MessageDeleted', handleMessageDeleted);
    _hubConnection?.on('messageDeleted', handleMessageDeleted);
    _hubConnection?.on('MessageDelivered', handleMessageDelivered);
    _hubConnection?.on('messageDelivered', handleMessageDelivered);
    _hubConnection?.on('ConversationCreated', handleConversationCreated);
    _hubConnection?.on('conversationCreated', handleConversationCreated);
    _hubConnection?.on('GroupCreated', handleConversationCreated);
    _hubConnection?.on('groupCreated', handleConversationCreated);
    _hubConnection?.on('ConversationUpdated', handleConversationUpdated);
    _hubConnection?.on('conversationUpdated', handleConversationUpdated);

    // 2. Typing Indicators
    _hubConnection?.on('UserTyping', handleUserTyping);
    _hubConnection?.on('userTyping', handleUserTyping);
    _hubConnection?.on('TypingStarted', handleTypingStart);
    _hubConnection?.on('typingStarted', handleTypingStart);
    _hubConnection?.on('TypingStopped', handleTypingStop);
    _hubConnection?.on('typingStopped', handleTypingStop);

    // 3. Read Receipts
    _hubConnection?.on('MessageRead', handleMessageRead);
    _hubConnection?.on('messageRead', handleMessageRead);

    // 4. Online / Offline Presence
    void handleUserOnline(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        if (arguments[0] is Map) {
          final data = _safeMap(arguments[0]);
          _userStatusController.add({...data, 'isOnline': true});
        } else {
          // Positional: (Guid userId)
          final userId = arguments[0]?.toString();
          _userStatusController.add({
            'userId': userId,
            'id': userId,
            'isOnline': true,
          });
        }
      }
    }

    void handleUserOffline(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        if (arguments[0] is Map) {
          final data = _safeMap(arguments[0]);
          final lastSeen = data['lastSeenAt'] ?? data['timestamp'];
          _userStatusController.add({
            ...data,
            'isOnline': false,
            if (lastSeen != null) 'lastSeenAt': lastSeen.toString(),
          });
        } else {
          // Positional: (Guid userId, DateTime lastSeenAt)
          final userId = arguments[0]?.toString();
          final lastSeen = arguments.length > 1 ? arguments[1]?.toString() : null;
          _userStatusController.add({
            'userId': userId,
            'id': userId,
            'isOnline': false,
            if (lastSeen != null) 'lastSeenAt': lastSeen,
          });
        }
      }
    }

    _hubConnection?.on('UserOnline', handleUserOnline);
    _hubConnection?.on('userOnline', handleUserOnline);
    _hubConnection?.on('UserOffline', handleUserOffline);
    _hubConnection?.on('userOffline', handleUserOffline);

    // 5. Notifications
    void handleNotification(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _notificationCreatedController.add(data);
          _realtimeSyncController.add({'type': 'notification', ...data});
        }
      }
    }

    _hubConnection?.on('NotificationCreated', handleNotification);
    _hubConnection?.on('notificationCreated', handleNotification);

    // 6. Real-time Task Updates
    void handleTask(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _taskUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'task', ...data});
        }
      }
    }

    _hubConnection?.on('TaskUpdated', handleTask);
    _hubConnection?.on('taskUpdated', handleTask);
    _hubConnection?.on('TaskCreated', handleTask);
    _hubConnection?.on('taskCreated', handleTask);
    _hubConnection?.on('TaskAssigned', handleTask);
    _hubConnection?.on('taskAssigned', handleTask);

    // 7. Real-time Project & Site Updates
    void handleProject(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _projectUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'project', ...data});
        }
      }
    }

    _hubConnection?.on('ProjectUpdated', handleProject);
    _hubConnection?.on('projectUpdated', handleProject);
    _hubConnection?.on('ProjectCreated', handleProject);
    _hubConnection?.on('projectCreated', handleProject);
    _hubConnection?.on('ProjectAssigned', handleProject);
    _hubConnection?.on('projectAssigned', handleProject);
    _hubConnection?.on('SiteUpdated', handleProject);
    _hubConnection?.on('siteUpdated', handleProject);
    _hubConnection?.on('SiteCreated', handleProject);

    // 8. Real-time Daily Site Reports Updates
    void handleReport(List<dynamic>? arguments, [String? eventName]) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          if (eventName != null) data['eventType'] ??= eventName;
          _reportUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'report', ...data});
        }
      }
    }

    for (final event in [
      'DailyReportCreated',
      'dailyReportCreated',
      'DailyReportSubmitted',
      'dailyReportSubmitted',
      'DailyReportApproved',
      'dailyReportApproved',
      'DailyReportRejected',
      'dailyReportRejected',
      'ReportCreated',
      'reportCreated',
      'ReportUpdated',
      'reportUpdated',
    ]) {
      _hubConnection?.on(event, (args) => handleReport(args, event));
    }

    _hubConnection?.on('DocumentPublished', (arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty && !_isDuplicateEvent(data)) {
          _realtimeSyncController.add({'type': 'document_published', ...data});
        }
      }
    });

    // 9. Real-time Attendance Events
    void handleAttendancePunch(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _attendancePunchedController.add(data);
          _realtimeSyncController.add({'type': 'attendance_punch', ...data});
        }
      }
    }

    _hubConnection?.on('AttendancePunched', handleAttendancePunch);
    _hubConnection?.on('attendancePunched', handleAttendancePunch);

    void handleAttendanceSheet(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _attendanceSheetController.add(data);
          _realtimeSyncController.add({'type': 'attendance_sheet', ...data});
        }
      }
    }

    _hubConnection?.on('DailySheetSubmitted', handleAttendanceSheet);
    _hubConnection?.on('dailySheetSubmitted', handleAttendanceSheet);
    _hubConnection?.on('MonthlySheetClosed', handleAttendanceSheet);
    _hubConnection?.on('monthlySheetClosed', handleAttendanceSheet);

    // 10. Real-time Tickets & Customer Portal Events
    void handleTicket(List<dynamic>? arguments, [String? eventName]) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          if (eventName != null) data['eventType'] ??= eventName;
          _ticketUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'ticket', ...data});
        }
      }
    }

    for (final event in [
      'TicketCreated',
      'ticketCreated',
      'TicketStatusChanged',
      'ticketStatusChanged',
      'TicketMessageReceived',
      'ticketMessageReceived',
      'TicketMessageCreated',
      'ticketMessageCreated',
      'TicketAssigned',
      'ticketAssigned',
      'CustomerTicketCreated',
      'customerTicketCreated',
      'CustomerTicketUpdated',
      'customerTicketUpdated',
      'CustomerTicketReplied',
      'customerTicketReplied',
    ]) {
      _hubConnection?.on(event, (args) => handleTicket(args, event));
    }

    // 11. Real-time Profile & Authorization Events (Web <-> Flutter synchronization)
    void handleProfile(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _profileUpdatedController.add(data);
          _realtimeSyncController.add({'type': 'profile', ...data});
        }
      }
    }

    void handleProfileImageChanged(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String? userId;
        String? newAvatarUrl;
        if (arguments[0] is Map) {
          final m = _safeMap(arguments[0]);
          userId = m['userId']?.toString() ?? m['id']?.toString();
          newAvatarUrl =
              m['profileImageUrl']?.toString() ??
              m['avatarUrl']?.toString() ??
              m['profilePictureUrl']?.toString();
        } else {
          userId = arguments[0]?.toString();
          if (arguments.length > 1) {
            newAvatarUrl = arguments[1]?.toString();
          }
        }
        final map = {
          'eventType': 'ProfileImageChanged',
          'userId': userId,
          'profileImageUrl': newAvatarUrl,
          'profilePictureUrl': newAvatarUrl,
        };
        _profileUpdatedController.add(map);
        _realtimeSyncController.add({'type': 'profile_image', ...map});
      }
    }

    void handleCoverImageChanged(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        String? userId;
        String? newCoverUrl;
        if (arguments[0] is Map) {
          final m = _safeMap(arguments[0]);
          userId = m['userId']?.toString() ?? m['id']?.toString();
          newCoverUrl =
              m['coverImageUrl']?.toString() ?? m['coverUrl']?.toString();
        } else {
          userId = arguments[0]?.toString();
          if (arguments.length > 1) {
            newCoverUrl = arguments[1]?.toString();
          }
        }
        final map = {
          'eventType': 'CoverImageChanged',
          'userId': userId,
          'coverImageUrl': newCoverUrl,
        };
        _profileUpdatedController.add(map);
        _realtimeSyncController.add({'type': 'cover_image', ...map});
      }
    }

    _hubConnection?.on('ProfileUpdated', handleProfile);
    _hubConnection?.on('profileUpdated', handleProfile);
    _hubConnection?.on('ProfileImageChanged', handleProfileImageChanged);
    _hubConnection?.on('profileImageChanged', handleProfileImageChanged);
    _hubConnection?.on('CoverImageChanged', handleCoverImageChanged);
    _hubConnection?.on('coverImageChanged', handleCoverImageChanged);
    _hubConnection?.on('JobTitleChanged', handleProfile);
    _hubConnection?.on('jobTitleChanged', handleProfile);
    _hubConnection?.on('DepartmentChanged', handleProfile);
    _hubConnection?.on('departmentChanged', handleProfile);
    _hubConnection?.on('RoleChanged', handleProfile);
    _hubConnection?.on('roleChanged', handleProfile);
    _hubConnection?.on('ProjectAccessChanged', handleProfile);
    _hubConnection?.on('projectAccessChanged', handleProfile);
    _hubConnection?.on('SiteAccessChanged', handleProfile);
    _hubConnection?.on('siteAccessChanged', handleProfile);

    // 12. Real-time MTI Intelligence (AI & Knowledge Contribution) Events (Section 10)
    void handleAiMessage(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _aiMessageStreamController.add(data);
          _realtimeSyncController.add({'type': 'ai_message', ...data});
        }
      }
    }

    _hubConnection?.on('AIMessageStarted', handleAiMessage);
    _hubConnection?.on('aiMessageStarted', handleAiMessage);
    _hubConnection?.on('AIMessageChunk', handleAiMessage);
    _hubConnection?.on('aiMessageChunk', handleAiMessage);
    _hubConnection?.on('AIMessageCompleted', handleAiMessage);
    _hubConnection?.on('aiMessageCompleted', handleAiMessage);
    _hubConnection?.on('AIMessageFailed', handleAiMessage);
    _hubConnection?.on('aiMessageFailed', handleAiMessage);

    void handleAiImageGenerating(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _aiImageGeneratingController.add(data);
          _realtimeSyncController.add({'type': 'ai_image_generating', ...data});
        }
      }
    }

    _hubConnection?.on('AIImageGenerating', handleAiImageGenerating);
    _hubConnection?.on('aiImageGenerating', handleAiImageGenerating);

    void handleAiQuota(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _aiQuotaController.add(data);
          _realtimeSyncController.add({'type': 'ai_quota', ...data});
        }
      }
    }

    _hubConnection?.on('AIQuotaWarning', handleAiQuota);
    _hubConnection?.on('aiQuotaWarning', handleAiQuota);
    _hubConnection?.on('AIQuotaExhausted', handleAiQuota);
    _hubConnection?.on('aiQuotaExhausted', handleAiQuota);

    void handleAiKnowledge(List<dynamic>? arguments) {
      if (arguments != null && arguments.isNotEmpty) {
        final data = _safeMap(arguments[0]);
        if (data.isNotEmpty) {
          _aiKnowledgeController.add(data);
          _realtimeSyncController.add({'type': 'ai_knowledge', ...data});
        }
      }
    }

    _hubConnection?.on('AIKnowledgeSubmitted', handleAiKnowledge);
    _hubConnection?.on('aiKnowledgeSubmitted', handleAiKnowledge);
    _hubConnection?.on('AIKnowledgeApproved', handleAiKnowledge);
    _hubConnection?.on('aiKnowledgeApproved', handleAiKnowledge);
    _hubConnection?.on('AIKnowledgeRejected', handleAiKnowledge);
    _hubConnection?.on('aiKnowledgeRejected', handleAiKnowledge);
  }

  /// Dispatches real-time events triggered from external notifications (e.g. FCM foreground)
  void notifyLocalRealtimeEvent(String entityType, Map<String, dynamic> data) {
    final lower = entityType.toLowerCase();
    final enrichedData = Map<String, dynamic>.from(data);
    _realtimeSyncController.add({'type': lower, ...enrichedData});

    if (lower.contains('task')) {
      _taskUpdatedController.add(enrichedData);
    } else if (lower.contains('project') || lower.contains('site')) {
      _projectUpdatedController.add(enrichedData);
    } else if (lower.contains('report')) {
      _reportUpdatedController.add(enrichedData);
    } else if (lower.contains('message') || lower.contains('chat')) {
      if (lower.contains('update') || lower.contains('edit')) {
        _messageUpdatedController.add(enrichedData);
      } else if (lower.contains('delete') || lower.contains('remove')) {
        _messageDeletedController.add(enrichedData);
      } else if (lower.contains('deliver')) {
        _messageDeliveredController.add(enrichedData);
      } else if (lower.contains('read')) {
        _messageReadController.add(enrichedData);
      } else {
        _messageReceivedController.add(enrichedData);
      }
    } else if (lower.contains('notification')) {
      _notificationCreatedController.add(enrichedData);
    } else if (lower.contains('attendance')) {
      _attendancePunchedController.add(enrichedData);
    } else if (lower.contains('ticket')) {
      _ticketUpdatedController.add(enrichedData);
    } else if (lower.contains('profile') || lower.contains('user')) {
      _profileUpdatedController.add(enrichedData);
    } else if (lower.contains('ai') || lower.contains('intelligence')) {
      _aiMessageStreamController.add(enrichedData);
    }
  }

  // Client-to-Server Methods
  Future<void> joinConversation(String conversationId) async {
    _currentJoinedConversationId = conversationId;
    if (!isConnected) {
      await connect();
    }
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('JoinConversation', args: [conversationId]);
      debugPrint('SignalR joined conversation: $conversationId');
    } catch (e) {
      debugPrint('invoke JoinConversation error: $e');
    }
  }

  Future<void> leaveConversation(String conversationId) async {
    if (_currentJoinedConversationId == conversationId) {
      _currentJoinedConversationId = null;
    }
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('LeaveConversation', args: [conversationId]);
      debugPrint('SignalR left conversation: $conversationId');
    } catch (e) {
      debugPrint('invoke LeaveConversation error: $e');
    }
  }

  Future<void> startTyping(String conversationId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('StartTyping', args: [conversationId]);
    } catch (e) {
      debugPrint('invoke StartTyping error: $e');
    }
  }

  Future<void> stopTyping(String conversationId) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('StopTyping', args: [conversationId]);
    } catch (e) {
      debugPrint('invoke StopTyping error: $e');
    }
  }

  Future<void> acknowledgeDelivery(
    String messageId,
    String conversationId,
  ) async {
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke(
        'AcknowledgeDelivery',
        args: [messageId, conversationId],
      );
    } catch (e) {
      debugPrint('invoke AcknowledgeDelivery error: $e');
    }
  }

  Future<void> joinProject(String projectId) async {
    _currentJoinedProjectId = projectId;
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('JoinProject', args: [projectId]);
    } catch (_) {
      try {
        await _hubConnection?.invoke('JoinProjectGroup', args: [projectId]);
      } catch (e) {
        debugPrint('invoke JoinProject error: $e');
      }
    }
  }

  Future<void> leaveProject(String projectId) async {
    if (_currentJoinedProjectId == projectId) {
      _currentJoinedProjectId = null;
    }
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('LeaveProject', args: [projectId]);
    } catch (e) {
      debugPrint('invoke LeaveProject error: $e');
    }
  }

  Future<void> joinSite(String siteId) async {
    _currentJoinedSiteId = siteId;
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('JoinSite', args: [siteId]);
    } catch (_) {
      try {
        await _hubConnection?.invoke('JoinSiteGroup', args: [siteId]);
      } catch (e) {
        debugPrint('invoke JoinSite error: $e');
      }
    }
  }

  Future<void> leaveSite(String siteId) async {
    if (_currentJoinedSiteId == siteId) {
      _currentJoinedSiteId = null;
    }
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('LeaveSite', args: [siteId]);
    } catch (e) {
      debugPrint('invoke LeaveSite error: $e');
    }
  }

  Future<void> joinTicket(String ticketId) async {
    _currentJoinedTicketId = ticketId;
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('JoinTicket', args: [ticketId]);
    } catch (_) {
      try {
        await _hubConnection?.invoke('JoinTicketGroup', args: [ticketId]);
      } catch (e) {
        debugPrint('invoke JoinTicket error: $e');
      }
    }
  }

  Future<void> leaveTicket(String ticketId) async {
    if (_currentJoinedTicketId == ticketId) {
      _currentJoinedTicketId = null;
    }
    if (!isConnected) return;
    try {
      await _hubConnection?.invoke('LeaveTicket', args: [ticketId]);
    } catch (_) {
      try {
        await _hubConnection?.invoke('LeaveTicketGroup', args: [ticketId]);
      } catch (e) {
        debugPrint('invoke LeaveTicket error: $e');
      }
    }
  }

  Future<void> joinTicketGroup(String ticketId) => joinTicket(ticketId);
  Future<void> leaveTicketGroup(String ticketId) => leaveTicket(ticketId);

  Future<void> disconnect() async {
    _autoReconnectTimer?.cancel();
    _currentJoinedConversationId = null;
    _currentJoinedProjectId = null;
    _currentJoinedSiteId = null;
    _currentJoinedTicketId = null;
    if (_hubConnection != null) {
      try {
        await _hubConnection?.stop();
      } catch (_) {}
      _hubConnection = null;
      _connectionStateController.add(false);
    }
  }

  void dispose() {
    disconnect();
  }
}

/// Alias for MtiRealtimeService matching the backend handover specification
typedef MtiRealtimeService = SignalRService;
