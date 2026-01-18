import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/student_repo.dart';

class StudentNotificationsTab extends StatefulWidget {
  const StudentNotificationsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<StudentNotificationsTab> createState() => _StudentNotificationsTabState();
}

class _StudentNotificationsTabState extends State<StudentNotificationsTab> {
  late final StudentRepo repo;
  bool loading = true;
  String? err;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    repo = StudentRepo(widget.api);
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; err = null; });
    try {
      items = await repo.notifications();
    } catch (_) {
      err = 'تعذر تحميل التنبيهات.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Text(err!, style: const TextStyle(color: Colors.red)));

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text('التنبيهات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (items.isEmpty) const Center(child: Padding(
            padding: EdgeInsets.only(top: 24),
            child: Text('لا توجد تنبيهات.'),
          )),
          ...items.map((n) => Card(
            child: ListTile(
              title: Text(n['title']?.toString() ?? ''),
              subtitle: Text(n['body']?.toString() ?? ''),
            ),
          )),
        ],
      ),
    );
  }
}
