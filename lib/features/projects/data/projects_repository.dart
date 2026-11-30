import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'project_model.dart';

class ManagedProjectsInfo {
  final bool isAdmin;
  final bool canCreateProjects;
  final Set<String> projectIds;

  const ManagedProjectsInfo({
    required this.isAdmin,
    required this.canCreateProjects,
    required this.projectIds,
  });

  const ManagedProjectsInfo.empty()
    : isAdmin = false,
      canCreateProjects = false,
      projectIds = const {};

  bool canManage(String? projectId) =>
      isAdmin || (projectId != null && projectIds.contains(projectId));

  factory ManagedProjectsInfo.fromJson(Map<String, dynamic> json) {
    final rawIds = json['projectIds'];
    final ids = <String>{};
    if (rawIds is List) {
      for (final id in rawIds) {
        final s = id?.toString() ?? '';
        if (s.isNotEmpty) ids.add(s);
      }
    }
    return ManagedProjectsInfo(
      isAdmin: json['isAdmin'] == true,
      canCreateProjects: json['canCreateProjects'] == true,
      projectIds: ids,
    );
  }
}

class ProjectsRepository {
  final DioClient _dioClient = DioClient();
  String? lastError;
  String? lastCreatedProjectId;

  String _parseDioError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message']?.toString() ?? data['title']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
      if (data['errors'] is Map) {
        final joined = (data['errors'] as Map)
            .values
            .expand((v) => v is List ? v : [v])
            .join(' • ');
        if (joined.isNotEmpty) return joined;
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    if (e.response?.statusCode == 403) {
      return 'ليس لديك صلاحية تنفيذ هذا الإجراء على هذا المشروع (403)';
    }
    return '$fallback (${e.response?.statusCode ?? e.type.name})';
  }

  Future<ManagedProjectsInfo> getManagedProjectIds() async {
    try {
      final response = await _dioClient.dio.get(
        ApiConstants.projectsManagedIds,
      );
      if (response.statusCode == 200 && response.data != null) {
        final raw = response.data;
        final inner =
            (raw is Map) ? (raw['data'] ?? raw['Data'] ?? raw) : raw;
        if (inner is Map) {
          return ManagedProjectsInfo.fromJson(
            Map<String, dynamic>.from(inner),
          );
        }
      }
    } catch (e) {
      debugPrint('[ProjectsRepository] getManagedProjectIds error: $e');
    }
    return const ManagedProjectsInfo.empty();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is Map) {
      final nestedData =
          data['data'] ?? data['Data'] ?? data['result'] ?? data['Result'];
      if (nestedData is List) return nestedData;
      if (nestedData is Map) {
        final innerItems =
            nestedData['items'] ??
            nestedData['Items'] ??
            nestedData['data'] ??
            nestedData['Data'] ??
            nestedData['values'] ??
            nestedData['Values'];
        if (innerItems is List) return innerItems;
      }
      final directItems =
          data['items'] ??
          data['Items'] ??
          data['values'] ??
          data['Values'] ??
          data['records'] ??
          data['Records'];
      if (directItems is List) return directItems;
    }
    return [];
  }

  Future<List<ProjectModel>> getProjects({bool allActive = false}) async {
    try {
      final response = await _dioClient.dio.get(
        ApiConstants.projects,
        queryParameters: allActive ? {'allActive': 'true'} : null,
      );
      if (response.statusCode == 200 && response.data != null) {
        final list = _extractList(response.data);
        final List<ProjectModel> projects = [];
        for (final raw in list) {
          try {
            if (raw is Map) {
              projects.add(
                ProjectModel.fromJson(Map<String, dynamic>.from(raw)),
              );
            }
          } catch (e) {
            debugPrint('[ProjectsRepository] Error parsing project item: $e');
          }
        }
        return projects;
      }
      throw Exception(
        'تعذر جلب المشاريع من الخادم (${response.statusCode ?? 'غير معروف'}).',
      );
    } on DioException catch (e) {
      throw Exception(
        _parseDioError(e, 'تعذر الاتصال بالخادم أثناء جلب المشاريع'),
      );
    }
  }

  Future<ProjectModel?> getProjectDetails(String projectId) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.projects}/$projectId',
      );
      if (response.statusCode == 200 && response.data != null) {
        final raw = response.data;
        final resData =
            (raw is Map) ? (raw['data'] ?? raw['Data'] ?? raw) : raw;
        if (resData is Map) {
          return ProjectModel.fromJson(Map<String, dynamic>.from(resData));
        }
      }
    } catch (e, stack) {
      debugPrint('[ProjectsRepository] getProjectDetails error: $e\n$stack');
    }
    return null;
  }

  Future<bool> updateProject(
    String projectId,
    Map<String, dynamic> data,
  ) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.put(
        '${ApiConstants.projects}/$projectId',
        data: data,
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر تحديث المشروع (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'تعذر تحديث المشروع');
      debugPrint('[ProjectsRepository] updateProject error: $lastError');
      return false;
    }
  }

  Future<bool> deleteProject(String projectId) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.delete(
        '${ApiConstants.projects}/$projectId',
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر حذف المشروع (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'تعذر حذف المشروع');
      debugPrint('[ProjectsRepository] deleteProject error: $lastError');
      return false;
    }
  }

  Future<List<SiteModel>> getSites({
    String? projectId,
    bool allActive = false,
  }) async {
    try {
      final url =
          projectId != null
              ? '${ApiConstants.projects}/$projectId/sites'
              : ApiConstants.sites;
      final response = await _dioClient.dio.get(
        url,
        queryParameters: allActive ? {'allActive': 'true'} : null,
      );
      if (response.statusCode == 200 && response.data != null) {
        final list = _extractList(response.data);
        final List<SiteModel> sites = [];
        for (final raw in list) {
          try {
            if (raw is Map) {
              sites.add(SiteModel.fromJson(Map<String, dynamic>.from(raw)));
            }
          } catch (e) {
            debugPrint('[ProjectsRepository] Error parsing site item: $e');
          }
        }
        return sites;
      }
      throw Exception(
        'تعذر جلب المواقع من الخادم (${response.statusCode ?? 'غير معروف'}).',
      );
    } on DioException catch (e) {
      throw Exception(
        _parseDioError(e, 'تعذر الاتصال بالخادم أثناء جلب المواقع'),
      );
    }
  }

  Future<bool> createProject(Map<String, dynamic> data) async {
    lastError = null;
    lastCreatedProjectId = null;
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.projects,
        data: data,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final raw = response.data;
        if (raw is Map) {
          final inner = raw['data'] ?? raw['Data'] ?? raw;
          if (inner is Map) {
            lastCreatedProjectId = inner['id']?.toString();
          }
        }
        return true;
      }
      lastError = 'تعذر إنشاء المشروع (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل إنشاء المشروع');
      debugPrint('[ProjectsRepository] createProject error: $lastError');
      return false;
    }
  }

  Future<bool> createSite(String projectId, Map<String, dynamic> data) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.projects}/$projectId/sites',
        data: data,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      lastError = 'تعذر إضافة الموقع (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل إضافة الموقع');
      debugPrint('[ProjectsRepository] createSite error: $lastError');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getProjectMembers(String projectId) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.projects}/$projectId/members',
      );
      if (response.statusCode == 200 && response.data != null) {
        return _extractList(response.data)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('[ProjectsRepository] getProjectMembers error: $e');
    }
    return [];
  }

  Future<bool> addProjectMember(
    String projectId, {
    required String userId,
    String? projectRole,
    bool isPrimary = false,
  }) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.projects}/$projectId/members',
        data: {
          'userId': userId,
          if (projectRole != null && projectRole.isNotEmpty)
            'projectRole': projectRole,
          'isPrimary': isPrimary,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      lastError = 'تعذر إضافة العضو (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل إضافة العضو للمشروع');
      return false;
    }
  }

  Future<bool> removeProjectMember(String projectId, String memberId) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.delete(
        '${ApiConstants.projects}/$projectId/members/$memberId',
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر إزالة العضو (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل إزالة العضو');
      return false;
    }
  }

  Future<bool> updateProjectMember(
    String projectId,
    String memberId, {
    required String projectRole,
    bool isPrimary = false,
    bool isActive = true,
  }) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.put(
        '${ApiConstants.projects}/$projectId/members/$memberId',
        data: {
          'projectRole': projectRole,
          'isPrimary': isPrimary,
          'isActive': isActive,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر تحديث دور العضو (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل تحديث دور العضو');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getProjectTeams(String projectId) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.projects}/$projectId/teams',
      );
      if (response.statusCode == 200 && response.data != null) {
        return _extractList(response.data)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('[ProjectsRepository] getProjectTeams error: $e');
    }
    return [];
  }

  Future<bool> assignProjectTeam(
    String projectId, {
    required String teamId,
    String? teamRole,
  }) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.post(
        '${ApiConstants.projects}/$projectId/teams',
        data: {
          'teamId': teamId,
          if (teamRole != null && teamRole.isNotEmpty) 'teamRole': teamRole,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      lastError = 'تعذر تعيين الفريق (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      final rawErr = _parseDioError(e, 'فشل تعيين القسم/الفريق للمشروع');
      if (rawErr.toLowerCase().contains('no active team members')) {
        lastError =
            'لا يمكن إسناد هذا الفريق لأن عدد أعضائه النشطين صفر — أضف أعضاء للفريق أولاً من الهيكل التنظيمي.';
      } else {
        lastError = rawErr;
      }
      return false;
    }
  }

  Future<bool> removeProjectTeam(
    String projectId,
    String projectTeamId,
  ) async {
    lastError = null;
    try {
      final response = await _dioClient.dio.delete(
        '${ApiConstants.projects}/$projectId/teams/$projectTeamId',
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      lastError = 'تعذر إزالة الفريق (${response.statusCode})';
      return false;
    } on DioException catch (e) {
      lastError = _parseDioError(e, 'فشل إزالة الفريق');
      return false;
    }
  }
}
