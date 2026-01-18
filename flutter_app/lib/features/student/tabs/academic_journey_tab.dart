import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';

class AcademicJourneyTab extends StatefulWidget {
  const AcademicJourneyTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<AcademicJourneyTab> createState() => _AcademicJourneyTabState();
}

class _AcademicJourneyTabState extends State<AcademicJourneyTab> {
  bool loading = true;
  String? err;
  Map<String, dynamic>? data;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      err = null;
    });
    try {
      final res = await widget.api.dio.get('/student/journey');
      data = (res.data as Map).cast<String, dynamic>();
    } catch (_) {
      err = 'تعذر تحميل رحلتي الدراسية';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Text(err!, style: const TextStyle(color: Colors.red)));

    final uni = (data?['university'] as Map?)?.cast<String, dynamic>();
    final student = (data?['student'] as Map?)?.cast<String, dynamic>();
    final courses = (data?['courses'] as List? ?? []).cast<Map<String, dynamic>>();

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('بياناتي الأكاديمية', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('الجامعة: ${uni?['name'] ?? 'غير محددة'}'),
                  Text('التخصص: ${student?['major'] ?? 'غير محدد'}'),
                  Text('المستوى: ${student?['level'] ?? 'غير محدد'}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('المقررات ومخرجات التعلم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (courses.isEmpty)
            const Text('لا توجد مقررات مرتبطة بجامعتك بعد. اطلب من الكلية إضافة المقررات والمخرجات.'),
          ...courses.map((c) {
            final outcomes = (c['outcomes'] as List? ?? []).cast<Map<String, dynamic>>();
            final code = (c['code'] ?? '').toString();
            return Card(
              child: ExpansionTile(
                title: Text(code.isEmpty ? (c['title']?.toString() ?? '') : '$code - ${c['title']}'),
                subtitle: Text('عدد المخرجات: ${outcomes.length}'),
                children: [
                  if (outcomes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('لا توجد مخرجات معرفة لهذا المقرر.'),
                    ),
                  ...outcomes.map((o) {
                    final avg = (o['feedbackAvg'] as num?)?.toDouble() ?? 0;
                    final count = (o['feedbackCount'] as num?)?.toInt() ?? 0;
                    return ListTile(
                      title: Text(o['title']?.toString() ?? ''),
                      subtitle: Text(count == 0 ? 'لا يوجد تقييم شركات بعد' : 'متوسط تقييم الشركات: $avg / 5 (عدد: $count)'),
                      leading: const Icon(Icons.check_circle_outline),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
