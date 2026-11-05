import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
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
    // 1. Primary Strategy: Option (B) - Dedicated Customer Portal Projects endpoint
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
        if (raw.isNotEmpty) {
          return raw
              .map(
                (e) => CustomerProjectModel.fromJson(e as Map<String, dynamic>),
              )
              .toList();
        }
      }
    } catch (_) {}

    // 2. Secondary Strategy: Option (A) - General Projects API (automatically filtered by customer account)
    try {
      final res = await _dio.dio.get(
        '/api/projects',
        queryParameters: {'pageNumber': 1, 'pageSize': 50},
      );
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List raw = [];
        if (d is List) {
          raw = d;
        } else if (d is Map && d['items'] is List) {
          raw = d['items'];
        } else if (d is Map && d['data'] is List) {
          raw = d['data'];
        } else if (d is Map && d['data'] is Map && d['data']['items'] is List) {
          raw = d['data']['items'];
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
    String? siteId,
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
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
          if (categoryId != null && categoryId.isNotEmpty)
            'categoryId': categoryId,
          'priority': priority,
          'subject': subject,
          'description': description ?? '',
          'mediaFileIds': mediaFileIds,
        },
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('[CustomerPortalRepository] createTicket error: ');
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

  /// Create unified customer with jobTitle and credentials (POST /api/customers/unified)
  Future<UnifiedCustomerModel?> createUnifiedCustomer({
    required String contactPerson,
    required String companyName,
    String? jobTitle,
    String? projectId,
    String? email,
    String? phoneNumber,
    String? username,
    String? password,
    String? address,
    File? avatarImage,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.customersUnified,
        data: {
          'contactPerson': contactPerson,
          'companyName': companyName,
          if (jobTitle != null && jobTitle.isNotEmpty) 'jobTitle': jobTitle,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (email != null && email.isNotEmpty) 'email': email,
          if (phoneNumber != null && phoneNumber.isNotEmpty) 'phoneNumber': phoneNumber,
          if (username != null && username.isNotEmpty) 'username': username,
          if (password != null && password.isNotEmpty) 'password': password,
          if (address != null && address.isNotEmpty) 'address': address,
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final d = res.data;
        final map = (d is Map && d['data'] is Map)
            ? Map<String, dynamic>.from(d['data'] as Map)
            : (d is Map ? Map<String, dynamic>.from(d) : null);
        if (map != null) {
          final customer = UnifiedCustomerModel.fromJson(map);
          if (avatarImage != null && customer.primaryUserId != null && customer.primaryUserId!.isNotEmpty) {
            await uploadUserAvatar(customer.primaryUserId!, avatarImage);
          }
          return customer;
        }
      }
    } catch (e) {
      debugPrint('[CustomerPortalRepository] createUnifiedCustomer error: $e');
      rethrow;
    }
    return null;
  }

  /// Upload / update user or customer avatar (POST /api/users/{userId}/avatar)
  Future<bool> uploadUserAvatar(String userId, File imageFile) async {
    try {
      final fileName = imageFile.path.replaceAll('\\', '/').split('/').last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
        ),
      });

      final res = await _dio.dio.post(
        ApiConstants.userAvatarUpload(userId),
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('[CustomerPortalRepository] uploadUserAvatar error: $e');
      return false;
    }
  }
}
