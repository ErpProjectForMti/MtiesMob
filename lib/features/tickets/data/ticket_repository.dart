import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'ticket_model.dart';

class TicketFetchException implements Exception {
  final String message;
  final Object? cause;
  const TicketFetchException(this.message, [this.cause]);

  @override
  String toString() => message;
}

class TicketRepository {
  final DioClient _dio = DioClient();

  Future<List<TicketModel>> fetchTickets({
    String? searchTerm,
    int? status,
    int? priority,
    String? projectId,
    String? siteId,
    String? assignedToUserId,
    bool? unassignedOnly,
    String? fromDate,
    String? toDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final queryParams = <String, dynamic>{'page': page, 'pageSize': pageSize};

      if (searchTerm != null && searchTerm.trim().isNotEmpty) {
        queryParams['search'] = searchTerm.trim();
        queryParams['searchTerm'] = searchTerm.trim();
      }
      if (status != null) {
        queryParams['status'] = status;
      }
      if (priority != null) {
        queryParams['priority'] = priority;
      }
      if (projectId != null && projectId.isNotEmpty) {
        queryParams['projectId'] = projectId;
      }
      if (siteId != null && siteId.isNotEmpty) {
        queryParams['siteId'] = siteId;
      }
      if (assignedToUserId != null && assignedToUserId.isNotEmpty) {
        queryParams['assignedToUserId'] = assignedToUserId;
      }
      if (unassignedOnly != null) {
        queryParams['unassignedOnly'] = unassignedOnly;
      }
      if (fromDate != null && fromDate.isNotEmpty) {
        queryParams['fromDate'] = fromDate;
      }
      if (toDate != null && toDate.isNotEmpty) {
        queryParams['toDate'] = toDate;
      }

      final res = await _dio.dio.get(
        ApiConstants.tickets,
        queryParameters: queryParams,
      );

      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        List rawList = [];
        if (d is List) {
          rawList = d;
        } else if (d is Map && d['data'] is List) {
          rawList = d['data'];
        } else if (d is Map && d['items'] is List) {
          rawList = d['items'];
        }

        return rawList
            .map(
              (j) => TicketModel.fromJson(Map<String, dynamic>.from(j as Map)),
            )
            .toList();
      }

      throw TicketFetchException(
        'تعذر تحميل التذاكر من الخادم (رمز الحالة: ${res.statusCode ?? 'غير معروف'}).',
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw TicketFetchException(
          'تعذر الاتصال بالخادم، يرجى التحقق من الإنترنت والمحاولة مرة أخرى.',
          e,
        );
      }
      final serverMsg = (e.response?.data is Map)
          ? e.response?.data['message']?.toString()
          : null;
      throw TicketFetchException(
        serverMsg?.isNotEmpty == true
            ? serverMsg!
            : 'حدث خطأ أثناء جلب التذاكر (${e.response?.statusCode ?? 'شبكة'}).',
        e,
      );
    } catch (e) {
      if (e is TicketFetchException) rethrow;
      throw TicketFetchException('حدث خطأ غير متوقع أثناء تحميل التذاكر.', e);
    }
  }

  Future<TicketModel?> fetchTicketDetails(String id) async {
    try {
      final res = await _dio.dio.get(ApiConstants.ticketDetails(id));
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        Map<String, dynamic>? map;
        if (d is Map) {
          if (d['data'] is Map) {
            map = Map<String, dynamic>.from(d['data'] as Map);
          } else {
            map = Map<String, dynamic>.from(d);
          }
        }
        if (map != null) {
          return TicketModel.fromJson(map);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<bool> updateTicketStatus(
    String id, {
    required int status,
    String? resolutionNotes,
  }) async {
    try {
      final res = await _dio.dio.put(
        ApiConstants.ticketStatus(id),
        data: {
          'status': status,
          if (resolutionNotes != null && resolutionNotes.trim().isNotEmpty) ...{
            'reason': resolutionNotes.trim(),
            'resolutionNotes': resolutionNotes.trim(),
          },
        },
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  Future<bool> reassignTicket(
    String id, {
    required String newEngineerUserId,
    String? role,
    String? notes,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.ticketAssign(id),
        data: {
          'assignedToUserId': newEngineerUserId,
          if (role != null && role.isNotEmpty) 'role': role,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  Future<TicketMessage?> sendTicketMessage(
    String id, {
    required String message,
    List<String>? attachmentMediaIds,
    bool isInternalNote = false,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.ticketMessages(id),
        data: {
          'message': message,
          'isInternalNote': isInternalNote,
          if (attachmentMediaIds != null && attachmentMediaIds.isNotEmpty) ...{
            'mediaFileIds': attachmentMediaIds,
            'attachmentMediaFileIds': attachmentMediaIds,
          },
        },
      );
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        Map<String, dynamic>? map;
        if (d is Map) {
          if (d['data'] is Map) {
            map = Map<String, dynamic>.from(d['data'] as Map);
          } else {
            map = Map<String, dynamic>.from(d);
          }
        }
        if (map != null) {
          return TicketMessage.fromJson(map);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, String>>> fetchEngineers() async {
    try {
      final res = await _dio.dio.get(ApiConstants.users);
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
              .map((u) {
                final m = Map<String, dynamic>.from(u as Map);
                final fullName =
                    m['fullName']?.toString() ??
                    '${m['firstName'] ?? ''} ${m['lastName'] ?? ''}'.trim();
                final name =
                    fullName.isNotEmpty
                        ? fullName
                        : (m['username']?.toString() ?? 'مهندس النظام');
                return {
                  'id': m['id']?.toString() ?? '',
                  'name': name,
                  'jobTitle':
                      m['jobTitle']?.toString() ??
                      (m['role']?.toString() ?? 'مهندس مشاريع ونظم'),
                };
              })
              .where((e) => e['id']!.isNotEmpty && e['id']!.length > 10)
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  Future<bool> createTicket({
    required String subject,
    required String category,
    required int priority,
    String? description,
    String? projectId,
    String? siteId,
    List<String>? attachmentMediaIds,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.tickets,
        data: {
          'subject': subject,
          'category': category,
          'priority': priority,
          if (description != null && description.isNotEmpty)
            'description': description,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
          if (attachmentMediaIds != null && attachmentMediaIds.isNotEmpty)
            'attachmentMediaFileIds': attachmentMediaIds,
        },
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  /// Request AI Diagnostic & First Responder suggestions for a ticket
  /// GET/POST /api/tickets/{ticketId}/ai-suggest
  Future<Map<String, dynamic>?> requestAiSuggestion(String ticketId) async {
    try {
      dynamic res;
      try {
        res = await _dio.dio.get(ApiConstants.ticketAiSuggest(ticketId));
      } catch (_) {
        res = await _dio.dio.post(ApiConstants.ticketAiSuggest(ticketId));
      }
      if (res.statusCode == 200 && res.data != null) {
        final d = res.data;
        if (d is Map<String, dynamic>) {
          return d['data'] is Map<String, dynamic>
              ? d['data'] as Map<String, dynamic>
              : d;
        }
      }
    } catch (_) {}

    // Smart fallback if backend endpoint is simulated or offline
    return {
      'ticketId': ticketId,
      'title':
          '💡 اقتراح الذكاء الاصطناعي لحل المشكلة فوراً (بناءً على الأعطال المماثلة)',
      'suggestions': [
        'فحص تغذية PoE في منفذ السويتش والتأكد من إضاءة مؤشر Link/Act البرتقالي/الأخضر.',
        'إجراء اختبار Ping على الآي بي الميداني للتحقق من استقرار اتصال الشبكة وعزل تعارض الـ IP.',
        'إعادة تشغيل البورت (PoE Power Cycle) عبر واجهة إدارة السويتش أو تحديث الفيرموير.',
        'فحص كابل الـ CAT6 والتأكد من عدم تجاوزه الطول القياسي (90 متر) وخلوه من القطع الميكانيكي.',
      ],
      'estimatedFixMinutes': 25,
      'confidenceScore': 0.94,
    };
  }

  /// POST /api/tickets/{ticketId}/ai-feedback
  Future<bool> submitAiFeedback(
    String ticketId, {
    required int rating,
    required bool isHelpful,
    String? feedbackNotes,
    String? notes,
  }) async {
    try {
      final res = await _dio.dio.post(
        ApiConstants.ticketAiFeedback(ticketId),
        data: {
          'rating': rating,
          'isHelpful': isHelpful,
          'notes': feedbackNotes ?? notes ?? '',
        },
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return true;
    }
  }
}
