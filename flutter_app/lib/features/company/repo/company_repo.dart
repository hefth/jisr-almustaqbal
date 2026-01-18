import '../../../core/network/api_client.dart';

class CompanyRepo {
  CompanyRepo(this.api);
  final ApiClient api;

  Future<List<Map<String, dynamic>>> listSkills() async {
    final res = await api.dio.get('/company/skills');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> myOpportunitiesPaged({int page = 1, int limit = 20, String q = '', bool? isActive}) async {
    final qp = <String, dynamic>{'page': page, 'limit': limit};
    if (q.trim().isNotEmpty) qp['q'] = q.trim();
    if (isActive != null) qp['isActive'] = isActive;
    final res = await api.dio.get('/company/opportunities', queryParameters: qp);
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> myOpportunities() async {
    final m = await myOpportunitiesPaged(page: 1, limit: 100);
    return (m['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> createOpportunity({
    required String title,
    required String description,
    String? city,
    String? type,
    List<int>? skillIds,
  }) async {
    await api.dio.post('/company/opportunities', data: {
      'title': title,
      'description': description,
      'city': city,
      'type': type,
      'skillIds': skillIds,
    });
  }

  Future<void> toggleOpportunity(int id) async {
    await api.dio.post('/company/opportunities/$id/toggle');
  }

  Future<Map<String, dynamic>> updateOpportunitySkills(int oppId, List<Map<String, dynamic>> skills) async {
    final res = await api.dio.put('/company/opportunities/$oppId/skills', data: {'skills': skills});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> deleteOpportunity(int id) async {
    await api.dio.delete('/company/opportunities/$id');
  }

  Future<Map<String, dynamic>> applicationsPaged({int page = 1, int limit = 20, String? status, int? opportunityId, String q = ''}) async {
    final qp = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null && status.isNotEmpty) qp['status'] = status;
    if (opportunityId != null) qp['opportunityId'] = opportunityId;
    if (q.trim().isNotEmpty) qp['q'] = q.trim();
    final res = await api.dio.get('/company/applications', queryParameters: qp);
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> applications({String? status, int? opportunityId, String q = ''}) async {
    final m = await applicationsPaged(page: 1, limit: 100, status: status, opportunityId: opportunityId, q: q);
    return (m['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getStudentDetails(int studentId) async {
    final res = await api.dio.get('/company/students/$studentId');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> reportOverview() async {
    final res = await api.dio.get('/company/reports/overview');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> setApplicationStatus(int appId, String status) async {
    await api.dio.patch('/company/applications/$appId/status', data: {'status': status});
  }

  Future<void> createFeedback({
    int? courseId,
    int? outcomeId,
    required int rating,
    String? comment,
  }) async {
    await api.dio.post('/company/feedback', data: {
      'courseId': courseId,
      'outcomeId': outcomeId,
      'rating': rating,
      'comment': comment,
    });
  }

  Future<List<Map<String, dynamic>>> myFeedback() async {
    final res = await api.dio.get('/company/feedback');
    return (res.data as List).cast<Map<String, dynamic>>();
  }
}
