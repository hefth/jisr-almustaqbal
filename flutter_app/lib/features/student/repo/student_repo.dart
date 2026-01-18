import '../../../core/network/api_client.dart';
import 'package:dio/dio.dart';
import '../../../core/cache/simple_cache.dart';

class StudentRepo {
  StudentRepo(this.api);
  final ApiClient api;

  final _cache = SimpleCache();

  // Skills
  Future<List<Map<String, dynamic>>> getMySkills() async {
    final res = await api.dio.get('/student/skills');
    return (res.data as List).cast<Map<String, dynamic>>();
  }

  Future<void> selfAssessSkill(int skillId, int level) async {
    await api.dio.put('/student/skills/$skillId/self-assess', data: {'selfLevel': level});
  }

  Future<void> updateSkillEvidence(int skillId, String evidenceUrl) async {
    await api.dio.put('/student/skills/$skillId/evidence', data: {'evidenceUrl': evidenceUrl});
  }

  Future<List<Map<String, dynamic>>> recommendations() async {
    final res = await api.dio.get('/student/skills/recommendations');
    final data = (res.data as Map).cast<String, dynamic>();
    return (data['recommendations'] as List).cast<Map<String, dynamic>>();
  }

  // Profile
  Future<Map<String, dynamic>> getProfile() async {
    final res = await api.dio.get('/student/profile');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<void> updateProfile({String? major, int? level, String? bio}) async {
    await api.dio.put('/student/profile', data: {'major': major, 'level': level, 'bio': bio});
  }

  Future<void> addProject({required String title, String? description, String? url}) async {
    await api.dio.post('/student/projects', data: {'title': title, 'description': description, 'url': url});
  }

  Future<void> addCertificate({required String title, String? issuer, String? url}) async {
    await api.dio.post('/student/certificates', data: {'title': title, 'issuer': issuer, 'url': url});
  }

  Future<void> generateCV() async {
    await api.dio.post('/student/cv/generate');
  }

  Future<Map<String, dynamic>?> latestCV() async {
    final res = await api.dio.get('/student/cv/latest');
    if (res.data == null) return null;
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> shareCV() async {
    final res = await api.dio.post('/student/cv/share');
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> unshareCV() async {
    final res = await api.dio.post('/student/cv/unshare');
    return (res.data as Map).cast<String, dynamic>();
  }

  // Uploads
  Future<String> uploadCvPdf({required List<int> bytes, required String fileName}) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    final res = await api.dio.post('/student/upload/cv', data: form);
    return res.data['url'] as String;
  }

  Future<String> uploadCertificateFile({required String title, String? issuer, required List<int> bytes, required String fileName}) async {
    final form = FormData.fromMap({
      'title': title,
      'issuer': issuer,
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    final res = await api.dio.post('/student/upload/certificate', data: form);
    return res.data['url'] as String;
  }

  // Opportunities / Notifications (MVP)
  Future<List<Map<String, dynamic>>> fetchOpportunities({String q = ''}) async {
    final key = 'student_opps:${q.trim().toLowerCase()}';
    final cached = await _cache.getJson<List<Map<String, dynamic>>>(
      key,
      maxAge: const Duration(minutes: 5),
      parse: (json) => (json as List).cast<Map<String, dynamic>>(),
    );
    if (cached != null) return cached;

    final res = await api.dio.get('/student/opportunities', queryParameters: q.isEmpty ? null : {'q': q});
    final list = (res.data as List).cast<Map<String, dynamic>>();
    await _cache.setJson(key, list);
    return list;
  }

  Future<Map<String, dynamic>> applyToOpportunity(int opportunityId) async {
    final res = await api.dio.post('/student/applications', data: {'opportunityId': opportunityId});
    return (res.data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> notifications() async {
    final res = await api.dio.get('/student/notifications');
    return (res.data as List).cast<Map<String, dynamic>>();
  }
}
