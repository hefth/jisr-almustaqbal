import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/university_repo.dart';

enum _ReportKind { loAttainment, impact, market, feedback }

class UniversityReportsTab extends StatefulWidget {
  const UniversityReportsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<UniversityReportsTab> createState() => _UniversityReportsTabState();
}

class _UniversityReportsTabState extends State<UniversityReportsTab> {
  late final UniversityRepo repo;

  bool loading = true;
  String? err;

  _ReportKind kind = _ReportKind.loAttainment;
  List<Map<String, dynamic>> courses = [];
  int? selectedCourseId;

  Map<String, dynamic>? report;

  @override
  void initState() {
    super.initState();
    repo = UniversityRepo(widget.api);
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      err = null;
    });
    try {
      courses = await repo.listCourses();
      if (courses.isNotEmpty && selectedCourseId == null) {
        selectedCourseId = (courses.first['id'] as num).toInt();
      }
      await loadReport();
    } catch (_) {
      err = 'تعذر تحميل التقارير';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadReport() async {
    report = null;
    try {
      switch (kind) {
        case _ReportKind.loAttainment:
          report = await repo.loAttainmentReport(courseId: selectedCourseId);
          break;
        case _ReportKind.impact:
          report = await repo.impactReport(top: 12);
          break;
        case _ReportKind.market:
          report = await repo.marketOverview();
          break;
        case _ReportKind.feedback:
          if (selectedCourseId == null) {
            report = {'error': 'NO_COURSE'};
          } else {
            report = await repo.feedbackSummary(courseId: selectedCourseId!);
          }
          break;
      }
    } catch (_) {
      report = {'error': true};
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Text(err!, style: const TextStyle(color: Colors.red)));

    final hasCourses = courses.isNotEmpty;

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text('التقارير', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          DropdownButtonFormField<_ReportKind>(
            value: kind,
            items: const [
              DropdownMenuItem(value: _ReportKind.loAttainment, child: Text('تحقق مخرجات التعلم (حسب تقييم الشركات)')),
              DropdownMenuItem(value: _ReportKind.feedback, child: Text('ملخص التقييمات لمقرر')),
              DropdownMenuItem(value: _ReportKind.impact, child: Text('الأثر: الطلب في السوق مقابل تغطية الطلاب')),
              DropdownMenuItem(value: _ReportKind.market, child: Text('نظرة عامة على سوق العمل')),
            ],
            onChanged: (v) async {
              if (v == null) return;
              setState(() => kind = v);
              setState(() => loading = true);
              await loadReport();
              if (mounted) setState(() => loading = false);
            },
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'نوع التقرير'),
          ),
          const SizedBox(height: 8),
          if (kind == _ReportKind.loAttainment || kind == _ReportKind.feedback) ...[
            DropdownButtonFormField<int>(
              value: selectedCourseId,
              items: courses
                  .map((c) => DropdownMenuItem(
                        value: (c['id'] as num).toInt(),
                        child: Text(c['title']?.toString() ?? '—'),
                      ))
                  .toList(),
              onChanged: !hasCourses
                  ? null
                  : (v) async {
                      setState(() => selectedCourseId = v);
                      setState(() => loading = true);
                      await loadReport();
                      if (mounted) setState(() => loading = false);
                    },
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'اختر مقرر'),
            ),
            const SizedBox(height: 12),
          ],
          if (!hasCourses && (kind == _ReportKind.loAttainment || kind == _ReportKind.feedback))
            const Text('لا توجد مقررات. أضف مقررًا من تبويب “المقررات”.', style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          _buildReport(),
        ],
      ),
    );
  }

  Widget _buildReport() {
    if (report == null) return const SizedBox.shrink();
    if (report?['error'] == true) return const Text('تعذر جلب التقرير.');
    if (report?['error'] == 'NO_COURSE') return const Text('اختر مقررًا أولًا.');

    switch (kind) {
      case _ReportKind.loAttainment:
        final title = report?['courseTitle']?.toString() ?? '—';
        final results = (report?['results'] as List? ?? []).cast<Map<String, dynamic>>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المقرر: $title', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (results.isEmpty) const Text('لا توجد بيانات تقييم بعد.'),
            ...results.map((r) => Card(
                  child: ListTile(
                    title: Text(r['outcomeTitle']?.toString() ?? ''),
                    subtitle: Text('تحقق متوسط: ${r['attainmentAvg'] ?? 0}% • عدد التقييمات: ${r['feedbackCount'] ?? 0}'),
                  ),
                )),
          ],
        );

      case _ReportKind.feedback:
        final title = report?['courseTitle']?.toString() ?? '—';
        final avg = report?['avgRating']?.toString() ?? '0';
        final dist = (report?['distribution'] as List? ?? []).cast<Map<String, dynamic>>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ملخص التقييمات — $title', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(child: ListTile(title: const Text('متوسط التقييم'), trailing: Text('$avg / 5'))),
            const SizedBox(height: 8),
            const Text('التوزيع', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...dist.map((d) => ListTile(
                  dense: true,
                  title: Text('⭐ ${d['rating']}'),
                  trailing: Text('${d['count']}'),
                )),
          ],
        );

      case _ReportKind.impact:
        final results = (report?['results'] as List? ?? []).cast<Map<String, dynamic>>();
        final studentsCount = report?['studentsCount'] ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('عدد طلاب الكلية: $studentsCount', style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 8),
            const Text('أفضل المهارات المطلوبة مقابل تغطية الطلاب', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...results.map((r) => Card(
                  child: ListTile(
                    title: Text(r['skillName']?.toString() ?? ''),
                    subtitle: Text('طلب السوق: ${r['demandCount']} • تغطية الطلاب: ${r['studentCoveragePct']}%'),
                  ),
                )),
          ],
        );

      case _ReportKind.market:
        final topSkills = (report?['topSkills'] as List? ?? []).cast<Map<String, dynamic>>();
        final topCities = (report?['topCities'] as List? ?? []).cast<Map<String, dynamic>>();
        final topTypes = (report?['topTypes'] as List? ?? []).cast<Map<String, dynamic>>();
        final recent = (report?['recentOpportunities'] as List? ?? []).cast<Map<String, dynamic>>();

        Widget chips(List<Map<String, dynamic>> items) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((x) => Chip(label: Text('${x['name']} (${x['count']})'))).toList(),
            );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('أكثر المهارات طلبًا', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            chips(topSkills),
            const SizedBox(height: 12),
            const Text('أكثر المدن', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            chips(topCities),
            const SizedBox(height: 12),
            const Text('أنواع الفرص', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            chips(topTypes),
            const SizedBox(height: 12),
            const Text('أحدث الفرص', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...recent.take(10).map((o) => Card(
                  child: ListTile(
                    title: Text(o['title']?.toString() ?? ''),
                    subtitle: Text('${o['company']} • ${o['city'] ?? '—'} • ${o['type'] ?? '—'}'),
                  ),
                )),
          ],
        );
    }
  }
}
