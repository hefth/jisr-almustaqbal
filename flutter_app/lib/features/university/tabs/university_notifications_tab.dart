import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/university_repo.dart';

class UniversityNotificationsTab extends StatefulWidget {
  const UniversityNotificationsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<UniversityNotificationsTab> createState() => _UniversityNotificationsTabState();
}

class _UniversityNotificationsTabState extends State<UniversityNotificationsTab> {
  late final UniversityRepo repo;
  bool loading = true;
  List<Map<String, dynamic>> students = [];

  int? selectedStudentId;
  final titleCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();
  bool sending = false;
  String? msg;

  @override
  void initState() {
    super.initState();
    repo = UniversityRepo(widget.api);
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    students = await repo.listStudents();
    if (students.isNotEmpty && selectedStudentId == null) {
      selectedStudentId = (students.first['id'] as num).toInt();
    }
    setState(() => loading = false);
  }

  Future<void> send() async {
    final sid = selectedStudentId;
    if (sid == null) return;
    final t = titleCtrl.text.trim();
    final b = bodyCtrl.text.trim();
    if (t.isEmpty || b.isEmpty) return;

    setState(() {
      sending = true;
      msg = null;
    });
    try {
      await repo.notifyStudent(studentId: sid, title: t, body: b);
      titleCtrl.clear();
      bodyCtrl.clear();
      setState(() => msg = 'تم الإرسال ✅');
    } catch (_) {
      setState(() => msg = 'فشل الإرسال');
    } finally {
      setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('إرسال تنبيه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        if (students.isEmpty) const Text('لا يوجد طلاب لإرسال التنبيهات.'),
        if (students.isNotEmpty)
          DropdownButtonFormField<int>(
            value: selectedStudentId,
            items: students.map((s) {
              final user = (s['user'] as Map?) ?? {};
              return DropdownMenuItem(
                value: (s['id'] as num).toInt(),
                child: Text(user['name']?.toString() ?? 'طالب'),
              );
            }).toList(),
            onChanged: (v) => setState(() => selectedStudentId = v),
            decoration: const InputDecoration(labelText: 'اختر طالب', border: OutlineInputBorder()),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: titleCtrl,
          decoration: const InputDecoration(labelText: 'العنوان', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: bodyCtrl,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'المحتوى', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        if (msg != null) Text(msg!, style: TextStyle(color: msg!.contains('✅') ? Colors.green : Colors.red)),
        FilledButton(
          onPressed: (sending || students.isEmpty) ? null : send,
          child: Text(sending ? 'جاري الإرسال...' : 'إرسال'),
        ),
        const SizedBox(height: 16),
        const Text('نصيحة: يمكنك إرسال التنبيه أيضًا من صفحة الطالب مباشرة.', style: TextStyle(color: Colors.black54)),
      ],
    );
  }
}
