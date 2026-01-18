import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/student_repo.dart';

class OpportunitiesTab extends StatefulWidget {
  const OpportunitiesTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<OpportunitiesTab> createState() => _OpportunitiesTabState();
}

class _OpportunitiesTabState extends State<OpportunitiesTab> {
  late final StudentRepo repo;
  final qCtrl = TextEditingController();

  bool loading = true;
  String? err;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    repo = StudentRepo(widget.api);
    load();
  }

  Future<void> load({String q = ''}) async {
    setState(() { loading = true; err = null; });
    try {
      items = await repo.fetchOpportunities(q: q);
    } catch (_) {
      err = 'تعذر تحميل الفرص.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> apply(int opportunityId) async {
    try {
      final res = await repo.applyToOpportunity(opportunityId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم التقديم ✅ (تطابق: ${res['matchScore']}%)')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فشل التقديم')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => load(q: qCtrl.text.trim()),
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(
            controller: qCtrl,
            decoration: InputDecoration(
              labelText: 'بحث عن فرصة',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_circle_left_outlined),
                onPressed: () => load(q: qCtrl.text.trim()),
              ),
            ),
            onSubmitted: (_) => load(q: qCtrl.text.trim()),
          ),
          const SizedBox(height: 12),
          if (loading) const LinearProgressIndicator(),
          if (err != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(err!, style: const TextStyle(color: Colors.red)),
          ),
          const SizedBox(height: 8),
          ...items.map((o) {
            final id = (o['id'] as num).toInt();
            final title = o['title']?.toString() ?? '';
            final company = (o['company'] as Map?)?['name']?.toString() ?? '';
            final city = o['city']?.toString() ?? '';
            final type = o['type']?.toString() ?? '';
            final desc = o['description']?.toString() ?? '';

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('الشركة: $company'),
                    if (city.isNotEmpty || type.isNotEmpty)
                      Text('الموقع: $city • النوع: $type'),
                    const SizedBox(height: 8),
                    Text(desc, maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: () => apply(id),
                        child: const Text('تقديم'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (!loading && items.isEmpty && err == null)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: Text('لا توجد فرص حالياً.')),
            ),
        ],
      ),
    );
  }
}
