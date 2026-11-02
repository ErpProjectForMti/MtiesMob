import '../../../core/network/dio_client.dart';
import 'customer_portal_models.dart';

class CustomerPortalRepository {
  final DioClient _dio = DioClient();

  Future<CustomerDashboardModel?> getDashboard() async {
    try {
      final res = await _dio.dio.get('/api/customer-portal/dashboard');
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        final map =
            d is Map<String, dynamic>
                ? (d['data'] is Map<String, dynamic>
                    ? d['data'] as Map<String, dynamic>
                    : d)
                : null;
        if (map != null) {
          return CustomerDashboardModel.fromJson(map);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<CustomerProjectModel>> getProjects() async {
    try {
      final res = await _dio.dio.get('/api/customer-portal/projects');
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        }
        return raw
            .map(
              (e) => CustomerProjectModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<CustomerSiteModel>> getSites() async {
    try {
      final res = await _dio.dio.get('/api/customer-portal/sites');
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        }
        return raw
            .map((e) => CustomerSiteModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<CustomerDocumentModel>> getPublishedDocuments() async {
    try {
      final res = await _dio.dio.get('/api/customer-portal/documents');
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        }
        return raw
            .map(
              (e) => CustomerDocumentModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<String?> getDocumentDownloadUrl(String documentId) async {
    try {
      final res = await _dio.dio.get(
        '/api/customer-portal/documents/$documentId/download',
      );
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is Map && d['data'] != null) {
          return d['data']?['downloadUrl']?.toString() ?? d['data']?.toString();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<CustomerTicketSummaryModel>> getTickets() async {
    try {
      final res = await _dio.dio.get('/api/customer-portal/tickets');
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        }
        return raw
            .map(
              (e) => CustomerTicketSummaryModel.fromJson(
                e as Map<String, dynamic>,
              ),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> createTicket({
    required String projectId,
    required String siteId,
    String? categoryId,
    required String priority,
    required String subject,
    String? description,
    List<String> mediaFileIds = const [],
  }) async {
    try {
      final res = await _dio.dio.post(
        '/api/customer-portal/tickets',
        data: {
          'projectId': projectId,
          'siteId': siteId,
          if (categoryId != null && categoryId.isNotEmpty)
            'categoryId': categoryId,
          'priority': priority,
          'subject': subject,
          'description': description ?? '',
          'mediaFileIds': mediaFileIds,
        },
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  Future<bool> replyToTicket({
    required String ticketId,
    required String message,
    List<String> attachmentIds = const [],
  }) async {
    try {
      final res = await _dio.dio.post(
        '/api/customer-portal/tickets/$ticketId/reply',
        data: {'message': message, 'attachmentIds': attachmentIds},
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
