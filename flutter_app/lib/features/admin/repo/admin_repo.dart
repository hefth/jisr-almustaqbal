import '../../../core/network/api_client.dart';

class AdminRepo {
  AdminRepo(this.api);
  final ApiClient api;

  Future<Map<String, dynamic>> dashboard() async {
    final res = await api.dio.get('/admin/dashboard');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> users({String q = '', int page = 1, int limit = 50}) async {
    final qp = <String, dynamic>{'page': page, 'limit': limit};
    if (q.isNotEmpty) qp['q'] = q;
    final res = await api.dio.get('/admin/users', queryParameters: qp);
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> disableUser(int id) async => api.dio.post('/admin/users/$id/disable');
  Future<void> enableUser(int id) async => api.dio.post('/admin/users/$id/enable');

  Future<List<Map<String, dynamic>>> opportunities() async {
    final res = await api.dio.get('/admin/opportunities');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<void> toggleOpportunity(int id) async => api.dio.post('/admin/opportunities/$id/toggle');

  Future<List<Map<String, dynamic>>> applications() async {
    final res = await api.dio.get('/admin/applications');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> broadcast({required String title, required String body, String role = 'ALL'}) async {
    final res = await api.dio.post('/admin/notifications/broadcast', data: {'title': title, 'body': body, 'role': role});
    return (res.data as Map).cast<String, dynamic>();
  }
}
