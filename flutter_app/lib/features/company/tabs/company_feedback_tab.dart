import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/company_repo.dart';

class CompanyFeedbackTab extends StatefulWidget {
  const CompanyFeedbackTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<CompanyFeedbackTab> createState() => _CompanyFeedbackTabState();
}

class _CompanyFeedbackTabState extends State<CompanyFeedbackTab> {
  late final CompanyRepo repo;

  final courseIdCtrl = TextEditingController();
  final outcomeIdCtrl = TextEditingController();
  final commentCtrl = TextEditingController();
  int rating = 3;

  bool loading = false;
  bool listLoading = true;
  String? msg;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    repo = CompanyRepo(widget.api);
    loadList();
  }

  Future<void> loadList() async {
    setState(() => listLoading = true);
    try {
      items = await repo.myFeedback();
    } finally {
      if (mounted) setState(() => listLoading = false);
    }
  }

  Future<void> submit() async {
    setState(() {
      loading = true;
      msg = null;
    });
    try {
      final courseId = int.tryParse(courseIdCtrl.text.trim());
      final outcomeId = int.tryParse(outcomeIdCtrl.text.trim());

      if (courseId == null && outcomeId == null) {
        setState(() => msg = '\u0623\u062f\u062e\u0644 Course ID \u0623\u0648 Outcome ID');
        return;
      }

      await repo.createFeedback(
        courseId: courseId,
        outcomeId: outcomeId,
        rating: rating,
        comment: commentCtrl.text.trim().isEmpty ? null : commentCtrl.text.trim(),
      );

      courseIdCtrl.clear();
      outcomeIdCtrl.clear();
      commentCtrl.clear();

      setState(() => msg = '\u062a\u0645 \u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u062a\u0642\u064a\u064a\u0645 \u2705');
      await loadList();
    } catch (_) {
      setState(() => msg = '\u0641\u0634\u0644 \u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u062a\u0642\u064a\u064a\u0645');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('\u062a\u0642\u064a\u064a\u0645 \u0627\u0644\u0645\u0646\u0647\u062c', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        TextField(
          controller: courseIdCtrl,
          decoration: const InputDecoration(labelText: 'Course ID (\u0627\u062e\u062a\u064a\u0627\u0631\u064a)', border: OutlineInputBorder()),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: outcomeIdCtrl,
          decoration: const InputDecoration(labelText: 'Outcome ID (\u0627\u062e\u062a\u064a\u0627\u0631\u064a)', border: OutlineInputBorder()),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('\u0627\u0644\u062a\u0642\u064a\u064a\u0645'),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: rating,
              items: [1, 2, 3, 4, 5]
                  .map((r) => DropdownMenuItem(value: r, child: Text('$r/5')))
                  .toList(),
              onChanged: (v) => setState(() => rating = v ?? 3),
            ),
          ],
        ),
        TextField(
          controller: commentCtrl,
          decoration: const InputDecoration(labelText: '\u0645\u0644\u0627\u062d\u0638\u0629', border: OutlineInputBorder()),
          maxLines: 3,
        ),
        const SizedBox(height: 8),
        if (msg != null)
          Text(msg!, style: TextStyle(color: msg!.contains('2705') ? Colors.green : Colors.red)),
        FilledButton(onPressed: loading ? null : submit, child: Text(loading ? '...' : '\u0625\u0631\u0633\u0627\u0644')),
        const SizedBox(height: 16),
        const Divider(),
        Row(
          children: [
            const Text('\u062a\u0642\u064a\u064a\u0645\u0627\u062a\u064a \u0627\u0644\u0633\u0627\u0628\u0642\u0629', style: TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(onPressed: loadList, icon: const Icon(Icons.refresh)),
          ],
        ),
        if (listLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        ...items.map((x) {
          final course = (x['course'] as Map?)?['title']?.toString();
          final outcome = (x['outcome'] as Map?)?['title']?.toString();
          return Card(
            child: ListTile(
              title: Text('\u062a\u0642\u064a\u064a\u0645: ${x['rating']}/5'),
              subtitle: Text([
                if (course != null) '\u0645\u0642\u0631\u0631: $course',
                if (outcome != null) '\u0645\u062e\u0631\u062c: $outcome',
                if (x['comment'] != null) '\u0645\u0644\u0627\u062d\u0638\u0629: ${x['comment']}',
              ].join('\n')),
            ),
          );
        }),
      ],
    );
  }
}
