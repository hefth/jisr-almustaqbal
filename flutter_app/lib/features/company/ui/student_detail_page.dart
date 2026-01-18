import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/network/api_client.dart';
import '../repo/company_repo.dart';

class StudentDetailPage extends StatefulWidget {
  const StudentDetailPage({super.key, required this.api, required this.studentId});
  final ApiClient api;
  final int studentId;

  @override
  State<StudentDetailPage> createState() => _StudentDetailPageState();
}

class _StudentDetailPageState extends State<StudentDetailPage> {
  late final CompanyRepo repo;
  bool loading = true;
  String? err;
  Map<String, dynamic>? st;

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
      st = await repo.getStudentDetails(widget.studentId);
    } catch (_) {
      err = 'تعذر تحميل بيانات الطالب';
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _open(String url) async {
    final u = Uri.tryParse(url);
    if (u == null) return;
    await launchUrl(u, mode: LaunchMode.externalApplication);
  }

  Future<void> _download(String url, {String filename = 'cv.pdf'}) async {
    try {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/$filename';
      await widget.api.dio.download(url, path);
      await OpenFilex.open(path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تنزيل الملف')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ملف الطالب')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : err != null
              ? Center(child: Text(err!, style: const TextStyle(color: Colors.red)))
              : RefreshIndicator(
                  onRefresh: load,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      _header(),
                      const SizedBox(height: 12),
                      _cvCard(),
                      const SizedBox(height: 12),
                      _skillsCard(),
                      const SizedBox(height: 12),
                      _projectsCard(),
                      const SizedBox(height: 12),
                      _certsCard(),
                    ],
                  ),
                ),
    );
  }

  Widget _header() {
    final user = (st?['user'] as Map?) ?? {};
    final uni = (st?['university'] as Map?) ?? {};
    return Card(
      child: ListTile(
        title: Text(user['name']?.toString() ?? ''),
        subtitle: Text([
          user['email']?.toString() ?? '',
          if ((st?['major'] ?? '') != null && (st?['major']?.toString() ?? '').isNotEmpty) 'تخصص: ${st?['major']}',
          if (uni['name'] != null) 'الجامعة: ${uni['name']}',
        ].where((x) => x.toString().trim().isNotEmpty).join(' • ')),
      ),
    );
  }

  Widget _cvCard() {
    final cv = st?['cvProfile'];
    String? pdfUrl;
    if (cv is Map && cv['content'] is Map) {
      final c = (cv['content'] as Map);
      pdfUrl = (c['pdfUrl'] ?? c['url'])?.toString();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('السيرة الذاتية', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (pdfUrl == null || pdfUrl.isEmpty)
              const Text('لا يوجد CV مرفوع بعد.')
            else
              Row(
                children: [
                  Expanded(child: Text(pdfUrl, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  TextButton(onPressed: () => _download(pdfUrl!, filename: 'cv_${widget.studentId}.pdf'), child: const Text('تنزيل')),
                  FilledButton(onPressed: () => _open(pdfUrl!), child: const Text('فتح')),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _skillsCard() {
    final skills = (st?['skills'] as List? ?? []);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('المهارات', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (skills.isEmpty) const Text('لا توجد مهارات.'),
            if (skills.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: skills.map((x) {
                  final m = (x as Map);
                  final sk = (m['skill'] as Map?) ?? {};
                  final name = sk['name']?.toString() ?? '';
                  final lvl = (m['selfLevel'] as num?)?.toInt() ?? 0;
                  return Chip(label: Text('$name ($lvl/5)'));
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _projectsCard() {
    final items = (st?['projects'] as List? ?? []);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('المشاريع', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (items.isEmpty) const Text('لا توجد مشاريع.'),
            ...items.map((p) {
              final m = (p as Map);
              final url = m['url']?.toString();
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(m['title']?.toString() ?? ''),
                subtitle: Text((m['description'] ?? url ?? '').toString()),
                trailing: (url != null && url.isNotEmpty)
                    ? IconButton(onPressed: () => _open(url), icon: const Icon(Icons.open_in_new))
                    : null,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _certsCard() {
    final items = (st?['certificates'] as List? ?? []);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('الشهادات', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (items.isEmpty) const Text('لا توجد شهادات.'),
            ...items.map((c) {
              final m = (c as Map);
              final url = m['url']?.toString();
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(m['title']?.toString() ?? ''),
                subtitle: Text((m['issuer'] ?? url ?? '').toString()),
                trailing: (url != null && url.isNotEmpty)
                    ? IconButton(onPressed: () => _open(url), icon: const Icon(Icons.open_in_new))
                    : null,
              );
            }),
          ],
        ),
      ),
    );
  }
}
