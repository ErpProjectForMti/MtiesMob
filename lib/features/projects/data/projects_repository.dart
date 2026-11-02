import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'project_model.dart';

class ProjectsRepository {
  final DioClient _dioClient = DioClient();

  Future<List<ProjectModel>> getProjects() async {
    try {
      final response = await _dioClient.dio.get(ApiConstants.projects);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map<String, dynamic>) {
          if (data['data'] is List) {
            items = data['data'] as List<dynamic>;
          } else if (data['data'] is Map<String, dynamic> &&
              data['data']['items'] is List) {
            items = data['data']['items'] as List<dynamic>;
          } else if (data['items'] is List) {
            items = data['items'] as List<dynamic>;
          }
        }

        return items
            .map((e) => ProjectModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<ProjectModel?> getProjectDetails(String projectId) async {
    try {
      final response = await _dioClient.dio.get(
        '${ApiConstants.projects}/$projectId',
      );
      if (response.statusCode == 200 && response.data != null) {
        final resData = response.data['data'] ?? response.data;
        return ProjectModel.fromJson(resData as Map<String, dynamic>);
      }
    } catch (_) {}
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
    } catch (_) {
      return false;
    }
  }

  Future<List<SiteModel>> getSites({String? projectId}) async {
    try {
      final url =
          projectId != null
              ? '${ApiConstants.projects}/$projectId/sites'
              : ApiConstants.sites;
      final response = await _dioClient.dio.get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = [];
        if (data is List) {
          items = data;
        } else if (data is Map<String, dynamic>) {
          if (data['data'] is List) {
            items = data['data'] as List<dynamic>;
          } else if (data['data'] is Map<String, dynamic> &&
              data['data']['items'] is List) {
            items = data['data']['items'] as List<dynamic>;
          } else if (data['items'] is List) {
            items = data['items'] as List<dynamic>;
          }
        }

        return items
            .map((e) => SiteModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> createProject(Map<String, dynamic> data) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.projects,
        data: data,
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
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
    } catch (_) {
      return false;
    }
  }
}
