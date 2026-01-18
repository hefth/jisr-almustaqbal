import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/company_repo.dart';

class CompanyReportsTab extends StatefulWidget {
  const CompanyReportsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<CompanyReportsTab> createState() => _CompanyReportsTabState();
}

class _CompanyReportsTabState extends State<CompanyReportsTab> {
  late final CompanyRepo repo;
  bool loading = true;
  Map<String, dynamic>? data;
  String? err;

  @override
  void initState() {
    super.initState();
    repo = CompanyRepo(widget.api);
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      err = null;
    });
    try {
      data = await repo.reportOverview();
    } catch (_) {
      err = 'تعذر تحميل التقارير';
    } finally {
      setState(() => loading = false);
    }
  }

  Widget _kpi(String title, dynamic value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(value.toString(), style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Text(err!, style: const TextStyle(color: Colors.red)));

    final statusDist = (data?['statusDist'] as List? ?? []);
    final topSkills = (data?['topSkills'] as List? ?? []);

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text('تقارير الشركة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SizedBox(width: 170, child: _kpi('الفرص', data?['opportunities'] ?? 0)),
              SizedBox(width: 170, child: _kpi('الفرص النشطة', data?['activeOpportunities'] ?? 0)),
              SizedBox(width: 170, child: _kpi('إجمالي الطلبات', data?['applications'] ?? 0)),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const Text('توزيع حالات الطلبات', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...statusDist.map((x) {
            final m = (x as Map);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m['status']?.toString() ?? ''),
              trailing: Text(((m['_count'] as Map?)?['status'] ?? 0).toString()),
            );
          }),
          const SizedBox(height: 12),
          const Divider(),
          const Text('أكثر المهارات تكراراً في فرص الشركة', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: topSkills.map((x) {
              final m = (x as Map);
              return Chip(label: Text('${m['name']} (${m['count']})'));
            }).toList(),
          ),
        ],
      ),
    );
  }
}
