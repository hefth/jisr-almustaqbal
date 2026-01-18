import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';

class AdminAuditTab extends StatefulWidget {
  const AdminAuditTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<AdminAuditTab> createState() => _AdminAuditTabState();
}

class _AdminAuditTabState extends State<AdminAuditTab> {
  bool loading = true;
  String? err;
  int page = 1;
  int total = 0;
  final int limit = 20;
  final List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    load(reset: true);
  }

  Future<void> load({required bool reset}) async {
    setState(() {
      loading = true;
      err = null;
      if (reset) {
        items.clear();
        page = 1;
        total = 0;
      }
    });
    try {
      final res = await widget.api.dio.get('/admin/audit', queryParameters: {'page': page, 'limit': limit});
      final data = (res.data as Map).cast<String, dynamic>();
      total = (data['total'] as num?)?.toInt() ?? 0;
      final next = (data['items'] as List).cast<Map<String, dynamic>>();
      items.addAll(next);
    } catch (_) {
      err = 'تعذر تحميل السجل';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading && items.isEmpty) return const Center(child: CircularProgressIndicator());
    if (err != null && items.isEmpty) return Center(child: Text(err!, style: const TextStyle(color: Colors.red)));

    final hasMore = items.length < total;

    return RefreshIndicator(
      onRefresh: () async {
        await load(reset: true);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length + (hasMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    page += 1;
                    await load(reset: false);
                  },
                  icon: const Icon(Icons.expand_more),
                  label: const Text('تحميل المزيد'),
                ),
              ),
            );
          }

          final m = items[i];
          final actor = (m['actor'] as Map?) ?? {};
          final when = (m['createdAt'] ?? '').toString();
          final title = '${m['action'] ?? ''} • ${m['entityType'] ?? ''}${m['entityId'] != null ? ' #${m['entityId']}' : ''}';
          final subtitle = '${actor['name'] ?? ''} (${actor['role'] ?? ''})\n$when';

          return Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(title),
              subtitle: Text(subtitle),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}
