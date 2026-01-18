import '../../../core/network/api_client.dart';

class UniversityRepo {
  UniversityRepo(this.api);
  final ApiClient api;

  /// Pagination-enabled courses list.
  /// Response: { items: [...], total: n, page: n, limit: n }
  Future<Map<String, dynamic>> listCoursesPaged({int page = 1, int limit = 20, String q = ''}) async {
    final qp = <String, dynamic>{'page': page, 'limit': limit};
    if (q.trim().isNotEmpty) qp['q'] = q.trim();
    final res = await api.dio.get('/university/courses', queryParameters: qp);
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> listCourses({String q = ''}) async {
    final m = await listCoursesPaged(page: 1, limit: 100, q: q);
    return (m['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createCourse({required String title, String? code}) async {
    final res = await api.dio.post('/university/courses', data: {'title': title, 'code': code});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> updateCourse(int id, {String? title, String? code}) async {
    final res = await api.dio.put('/university/courses/$id', data: {'title': title, 'code': code});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> deleteCourse(int id) async {
    await api.dio.delete('/university/courses/$id');
  }

  Future<List<Map<String, dynamic>>> listOutcomes() async {
    final res = await api.dio.get('/university/outcomes');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createOutcome(String title) async {
    final res = await api.dio.post('/university/outcomes', data: {'title': title});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> attachOutcome({required int courseId, required int outcomeId}) async {
    await api.dio.post('/university/courses/attach-outcome', data: {'courseId': courseId, 'outcomeId': outcomeId});
  }

  Future<void> detachOutcome({required int courseId, required int outcomeId}) async {
    await api.dio.delete('/university/courses/$courseId/outcomes/$outcomeId');
  }

  /// Pagination-enabled students list.
  /// Response: { items: [...], total: n, page: n, limit: n }
  Future<Map<String, dynamic>> listStudentsPaged({int page = 1, int limit = 20, String q = ''}) async {
    final qp = <String, dynamic>{'page': page, 'limit': limit};
    if (q.trim().isNotEmpty) qp['q'] = q.trim();
    final res = await api.dio.get('/university/students', queryParameters: qp);
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> listStudents({String q = ''}) async {
    final m = await listStudentsPaged(page: 1, limit: 100, q: q);
    return (m['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> studentProfile(int studentId) async {
    final res = await api.dio.get('/university/students/$studentId/profile');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> notifyStudent({required int studentId, required String title, required String body}) async {
    await api.dio.post('/university/notifications', data: {'studentId': studentId, 'title': title, 'body': body});
  }

  Future<Map<String, dynamic>> loAttainmentReport({int? courseId}) async {
    final res = await api.dio.get('/university/reports/lo-attainment', queryParameters: courseId == null ? null : {'courseId': courseId});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> marketOverview() async {
    final res = await api.dio.get('/university/market/overview');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> impactReport({int top = 12}) async {
    final res = await api.dio.get('/university/reports/impact', queryParameters: {'top': top});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> feedbackList({int? courseId}) async {
    final res = await api.dio.get('/university/feedback', queryParameters: courseId == null ? null : {'courseId': courseId});
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> feedbackSummary({required int courseId}) async {
    final res = await api.dio.get('/university/feedback/summary', queryParameters: {'courseId': courseId});
    return (res.data as Map).cast<String, dynamic>();
  }
}
