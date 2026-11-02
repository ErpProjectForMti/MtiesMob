import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';
import 'engineer_stats_model.dart';

class DashboardRepository {
  final DioClient _dioClient = DioClient();

  Future<EngineerStatsModel> getEngineerStats() async {
    final response = await _dioClient.dio.get(ApiConstants.engineerDashboard);

    if (response.statusCode == 200 && response.data != null) {
      final raw = response.data;
      final map =
          (raw is Map<String, dynamic> &&
                  raw.containsKey('data') &&
                  raw['data'] is Map<String, dynamic>)
              ? raw['data'] as Map<String, dynamic>
              : raw as Map<String, dynamic>;
      return EngineerStatsModel.fromJson(map);
    }
    throw Exception('فشل جلب بيانات لوحة التحكم');
  }
}
