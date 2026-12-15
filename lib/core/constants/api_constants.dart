class ApiConstants {
  static const String baseUrl = 'https://mtiapi.runasp.net';
  static const String fallbackBaseUrl = 'https://mti-api.kayan.solutions';
  static const String signalRHubUrl = 'https://mtiapi.runasp.net/hubs/project';
  static const String webPortalUrl = 'https://mticompany.runasp.net';

  // Auth Endpoints
  static const String login = '/api/Auth/login';
  static const String refreshToken = '/api/Auth/refresh-token';
  static const String logout = '/api/Auth/logout';
  static const String me = '/api/Auth/me';
  static const String users = '/api/Users';
  static const String profile = '/api/profile';
  static const String profileAvatar = '/api/profile/avatar';
  static const String profileCover = '/api/profile/cover';
  static const String userProfile = '/api/profile';
  static const String userPreferences = '/api/user/preferences';
  static const String userSessions = '/api/user/sessions';
  static String profileById(String id) => '/api/Profile/$id';
  static String userProfileById(String id) => '/api/Users/$id/profile';
  static String userAssignmentsById(String id) => '/api/Users/$id/assignments';
  static String userAvatar(String userId) =>
      '$baseUrl/api/users/$userId/avatar';
  static String userAvatarUpload(String userId) => '/api/users/$userId/avatar';
  static const String customersUnified = '/api/customers/unified';

  // WhatsApp OTP Password Reset (Authevo / Akedly Shield)
  static const String forgotPasswordSendOtp = '/api/auth/forgot-password-otp';
  static const String verifyOtp = '/api/auth/verify-otp';
  static const String resetPasswordOtp = '/api/auth/reset-password-otp';

  // Biometric Authentication Endpoints
  static const String biometricChallenge = '/api/Auth/biometric/challenge';
  static const String biometricRegister = '/api/Auth/biometric/register';
  static const String biometricLogin = '/api/Auth/biometric/login';
  static const String biometricDisable = '/api/Auth/biometric/disable';
  static const String biometricEnable = '/api/Auth/biometric/enable';
  static const String biometricDevices = '/api/Auth/devices';
  static String biometricDeviceRevoke(String deviceId) =>
      '/api/Auth/devices/$deviceId';

  // Dashboard Endpoints
  static const String engineerDashboard = '/api/dashboard/engineer';
  static const String technicalOfficeDashboard =
      '/api/dashboard/technical-office';

  // Projects & Sites
  static const String projects = '/api/Projects';
  static const String projectsManagedIds = '/api/projects/managed-ids';
  static const String sites = '/api/Sites';

  // Tasks
  static const String tasks = '/api/Tasks';

  // Daily Site Reports
  static const String dailySiteReports = '/api/daily-site-reports';
  static String dailySiteReportPdf(String id) =>
      '$baseUrl/api/daily-site-reports/$id/pdf';

  // Work Sessions
  static const String workSessions = '/api/work-sessions';
  static const String workSessionsStart = '/api/work-sessions/start';
  static const String workSessionsActive = '/api/work-sessions/active';
  static const String workSessionsMySessions = '/api/work-sessions/my-sessions';

  // Attendance & Timesheets (No GPS, Monthly Cycles & Daily Dispatch)
  static const String attendanceCheckIn = '/api/attendance/check-in';
  static const String attendanceCheckOut = '/api/attendance/check-out';
  static const String attendanceRecords = '/api/attendance/records';
  static const String attendanceSheets = '/api/attendance/sheets';
  static const String attendanceMonthlyCycle =
      '/api/attendance/sheets/monthly-cycle';
  static String attendanceCloseSheet(String sheetId) =>
      '/api/attendance/sheets/$sheetId/close-and-submit';
  static String attendanceApproveSheet(String sheetId) =>
      '/api/attendance/sheets/$sheetId/approve';
  static String attendanceRejectSheet(String sheetId) =>
      '/api/attendance/sheets/$sheetId/reject';
  static String attendanceSheetPdf(String sheetId) =>
      '$baseUrl/api/attendance/sheets/$sheetId/pdf';
  static const String attendanceDailyLog = '/api/attendance/daily-log';
  static const String attendanceTeam = '/api/attendance/team';
  static const String attendanceExport = '/api/attendance/export';
  static const String attendanceSheetsExport = '/api/attendance/sheets/export';

  // Materials, Warehouse & Field Assets
  static const String materials = '/api/materials-assets/materials';
  static const String materialsRequests = '/api/materials-assets/requests';
  static const String assets = '/api/materials-assets/assets';

  // Overtime Management
  static const String overtime = '/api/overtime';
  static const String overtimeSubmit = '/api/overtime';

  // Expenses & Accounting
  static const String expenses = '/api/expenses';
  static const String expensesMy = '/api/expenses/my';
  static const String accountingDashboard = '/api/Accounting/dashboard';
  static const String accountingInvoices = '/api/Accounting/invoices';
  static const String accountingCommercialDocuments =
      '/api/Accounting/commercial-documents';
  static const String accountingPayments = '/api/Accounting/payments';
  static const String accountingPurchaseOrders =
      '/api/Accounting/purchase-orders';

  // Security & CCTV Ticketing System
  static const String customerTickets = '/api/customer-portal/tickets';
  static const String adminTickets = '/api/tickets';
  static const String tickets = '/api/tickets';
  static String ticketDetails(String id) => '/api/tickets/$id';
  static String ticketStatus(String id) => '/api/tickets/$id/status';
  static String ticketAssign(String id) => '/api/tickets/$id/assign';
  static String ticketMessages(String id) => '/api/tickets/$id/messages';
  static String ticketAiSuggest(String id) => '/api/tickets/$id/ai-suggest';

  // Chat
  static const String chatConversations = '/api/Chat/conversations';
  static const String chatContacts = '/api/Chat/contacts';
  static const String chatAllowedUsers = '/api/Chat/allowed-users';
  static const String chatDirectConversation = '/api/Chat/conversations/direct';
  static const String chatProjectConversation =
      '/api/Chat/conversations/project';
  static const String chatSiteConversation = '/api/Chat/conversations/site';
  static const String chatGroupConversation = '/api/Chat/conversations/group';
  static const String chatMessages = '/api/Chat/messages';
  static String chatMessageById(String id) => '/api/Chat/messages/$id';
  static String chatMessageDelivered(String id) =>
      '/api/Chat/messages/$id/delivered';
  static String chatConversationRead(String id) =>
      '/api/Chat/conversations/$id/read';

  // Notifications & Sync & Devices
  static const String notifications = '/api/Notifications';
  static const String notificationDevices = '/api/notifications/devices';
  static const String notificationTestPush = '/api/notifications/test-push';
  static const String notificationFcmStatus = '/api/notifications/fcm-status';
  static const String sync = '/api/Sync';
  static const String syncChanges = '/api/Sync/changes';
  static const String syncOfflineBatch = '/api/sync/offline-batch';
  static const String syncPush = '/api/sync/push';
  static const String syncPull = '/api/sync/pull';

  // Media & Storage
  static const String mediaUpload = '/api/Media/upload';
  static const String mediaUploadUrl = '/api/Media/upload-url';
  static const String mediaAuthorize = '/api/Media/authorize-upload';
  static const String mediaFinalize = '/api/Media/finalize-upload';
  static String mediaDownload(
    String mediaId, {
    String? token,
    bool inline = true,
  }) {
    final query = <String>[];
    if (inline) query.add('inline=true');
    if (token != null && token.isNotEmpty) query.add('token=$token');
    final qStr = query.isNotEmpty ? '?${query.join('&')}' : '';
    return '$baseUrl/api/Media/$mediaId/download$qStr';
  }

  static String mediaStream(String mediaId, {String? token}) {
    final qStr = (token != null && token.isNotEmpty) ? '?token=$token' : '';
    return '$baseUrl/api/Media/$mediaId/stream$qStr';
  }

  static String mediaView(String mediaId) => '$baseUrl/api/media/$mediaId/view';

  // Documents & Drawings
  static const String documents = '/api/documents';
  static const String drawings = '/api/Drawings';
  static const String drawingsDatasheets = '/api/Drawings/datasheets';
  static const String drawingsBoq = '/api/Drawings/boq';
  static const String dataSheets = '/api/DataSheets';
  static const String technicalOfficeBoq = '/api/technical-office/boq';
  static const String technicalOfficeOffers =
      '/api/technical-office/technical-offers';
  static const String commercialOfficeOffers =
      '/api/technical-office/commercial-offers';
  static String projectTechnicalOffers(String projectId) =>
      '/api/technical-office/projects/$projectId/technical-offers';
  static String projectCommercialOffers(String projectId) =>
      '/api/technical-office/projects/$projectId/commercial-offers';

  // Customer Documents & Publishing
  static const String customerDocumentsPublish =
      '/api/customer-documents/publish';
  static const String customerDocumentsUnpublish =
      '/api/customer-documents/unpublish';
  static const String customerDocumentsBatchPublish =
      '/api/customer-documents/batch-publish';
  static const String customerDocumentsPublished =
      '/api/customer-documents/published';

  // MTI Intelligence & AI Assistant 2.0
  static const String aiMeQuota = '/api/ai/me/quota';
  static const String aiCapabilities = '/api/ai/capabilities';
  static const String aiConversations = '/api/ai/conversations';
  static String aiConversationById(String id) => '/api/ai/conversations/$id';
  static String aiConversationMessages(String id) =>
      '/api/ai/conversations/$id/messages';
  static String aiConversationMessageEdit(
    String conversationId,
    String messageId,
  ) => '/api/ai/conversations/$conversationId/messages/$messageId';
  static String aiMessageFeedback(String id) => '/api/ai/messages/$id/feedback';
  static String aiMessageExport(String id) => '/api/ai/messages/$id/export';
  static String aiMessageExportDownload(String id, String format) =>
      '/api/ai/messages/$id/export/download?format=$format';
  static const String aiSendMessage = '/api/ai/chat/message';
  static const String aiUsage = '/api/ai/me/quota';
  static const String aiFeedback = '/api/ai/feedback';
  static const String aiKnowledgeContribute = '/api/ai/knowledge/contribute';
  static const String aiKnowledgeMySubmissions =
      '/api/ai/knowledge/my-submissions';
  static const String aiKnowledgeArticles = '/api/ai/knowledge/articles';
  static String aiKnowledgeArticleById(String id) =>
      '/api/ai/knowledge/articles/$id';

  // Search & Audit
  static const String search = '/api/search';
  static const String auditLogs = '/api/Audit';
  static String ticketAiFeedback(String ticketId) =>
      '/api/tickets/$ticketId/ai-feedback';

  // Admin Users, Permissions & Master Data
  static String userById(String id) => '/api/Users/$id';
  static String userResetPassword(String id) => '/api/Users/$id/reset-password';
  static String userStatus(String id) => '/api/Users/$id/status';
  static const String adminPermissions = '/api/admin/permissions';
  static const String adminMasterData = '/api/admin/master-data';
  static const String adminMasterDataCategories =
      '/api/admin/master-data/categories';
  static String adminMasterDataById(String id) => '/api/admin/master-data/$id';
  static String adminMasterDataStatus(String id) =>
      '/api/admin/master-data/$id/status';

  // Organization & RACI
  static const String orgDepartments = '/api/organization/departments';
  static const String orgDepartmentsTree = '/api/organization/departments/tree';
  static const String orgTeams = '/api/organization/teams';
  static const String orgRaci = '/api/organization/raci';
  static const String orgWorkloadTeams = '/api/organization/workload/teams';
  static const String orgWorkloadUsers = '/api/organization/workload/users';
  static const String orgWorkloadProjects =
      '/api/organization/workload/projects';
  static const String orgDelegations = '/api/organization/delegations';

  // Reports, Analytics (BI) & Activity
  static const String reportsDashboardStats = '/api/reports/dashboard-stats';
  static const String reportsEngineerStats = '/api/reports/engineer-stats';
  static const String reportsCatalog = '/api/reports/catalog';
  static const String reportsExport = '/api/reports/export';
  static const String activityTimeline = '/api/activity';
}
