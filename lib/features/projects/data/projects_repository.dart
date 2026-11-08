import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'project_model.dart';

class ProjectsRepository {
  final DioClient _dioClient = DioClient();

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
    } catch (e, stack) {
      debugPrint('[ProjectsRepository] getProjects error: $e\n$stack');
    }
    return [];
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
    try {
      final response = await _dioClient.dio.put(
        '${ApiConstants.projects}/$projectId',
        data: data,
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('[ProjectsRepository] updateProject error: $e');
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
    } catch (e, stack) {
      debugPrint('[ProjectsRepository] getSites error: $e\n$stack');
    }
    return [];
  }

  Future<bool> createProject(Map<String, dynamic> data) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.projects,
        data: data,
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('[ProjectsRepository] createProject error: $e');
      return false;
    }
  }

  Future<bool> createSite(Map<String, dynamic> data) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.sites,
        data: data,
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('[ProjectsRepository] createSite error: $e');
      return false;
    }
  }
}
