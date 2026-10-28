class ApiConstants {
  static const String baseUrl = 'https://mtiapi.runasp.net';
  static const String signalRHubUrl = 'https://mtiapi.runasp.net/hubs/project';
  static const String webPortalUrl = 'https://mticompany.runasp.net';

  // Auth Endpoints
  static const String login = '/api/Auth/login';
  static const String refreshToken = '/api/Auth/refresh-token';
  static const String logout = '/api/Auth/logout';
  static const String me = '/api/Auth/me';
  static const String users = '/api/Users';

  // Dashboard Endpoints
  static const String engineerDashboard = '/api/dashboard/engineer';
  static const String technicalOfficeDashboard = '/api/dashboard/technical-office';

  // Projects & Sites
  static const String projects = '/api/Projects';
  static const String sites = '/api/Sites';

  // Tasks
  static const String tasks = '/api/Tasks';

  // Daily Site Reports
  static const String dailySiteReports = '/api/DailySiteReports';

  // Chat
  static const String chatConversations = '/api/Chat/conversations';
  static const String chatContacts = '/api/Chat/contacts';
  static const String chatAllowedUsers = '/api/Chat/allowed-users';
  static const String chatDirectConversation = '/api/Chat/conversations/direct';
  static const String chatProjectConversation = '/api/Chat/conversations/project';
  static const String chatSiteConversation = '/api/Chat/conversations/site';
  static const String chatMessages = '/api/Chat/messages';

  // Notifications & Sync & Devices
  static const String notifications = '/api/Notifications';
  static const String notificationDevices = '/api/notifications/devices';
  static const String notificationTestPush = '/api/notifications/test-push';
  static const String notificationFcmStatus = '/api/notifications/fcm-status';
  static const String sync = '/api/Sync';

  // Media & Storage
  static const String mediaUpload = '/api/Media/upload';
  static const String mediaAuthorize = '/api/Media/authorize-upload';
  static const String mediaFinalize = '/api/Media/finalize-upload';
  static String mediaDownload(String mediaId) => '$baseUrl/api/Media/$mediaId/download';

  // Documents & Drawings
  static const String documents = '/api/documents';
  static const String drawings = '/api/Drawings';
}
