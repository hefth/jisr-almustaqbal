import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';
import '../repo/student_repo.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final StudentRepo repo;

  bool loading = true;
  String? err;
  Map<String, dynamic>? profile;

  final majorCtrl = TextEditingController();
  final levelCtrl = TextEditingController();
  final bioCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    repo = StudentRepo(widget.api);
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; err = null; });
    try {
      profile = await repo.getProfile();
      majorCtrl.text = profile?['major']?.toString() ?? '';
      levelCtrl.text = profile?['level']?.toString() ?? '';
      bioCtrl.text = profile?['bio']?.toString() ?? '';
    } catch (_) {
      err = '\u062a\u0639\u0630\u0631 \u062a\u062d\u0645\u064a\u0644 \u0627\u0644\u0645\u0644\u0641 \u0627\u0644\u0645\u0647\u0646\u064a.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveProfile() async {
    try {
      final lvl = int.tryParse(levelCtrl.text.trim());
      await repo.updateProfile(
        major: majorCtrl.text.trim().isEmpty ? null : majorCtrl.text.trim(),
        level: lvl,
        bio: bioCtrl.text.trim().isEmpty ? null : bioCtrl.text.trim(),
      );
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u062a\u0645 \u062d\u0641\u0638 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u2705')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u0641\u0634\u0644 \u062d\u0641\u0638 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a')));
    }
  }

  Future<void> addProject() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    final url = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('\u0625\u0636\u0627\u0641\u0629 \u0645\u0634\u0631\u0648\u0639'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: '\u0639\u0646\u0648\u0627\u0646', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: desc, decoration: const InputDecoration(labelText: '\u0648\u0635\u0641 (\u0627\u062e\u062a\u064a\u0627\u0631\u064a)', border: OutlineInputBorder()), maxLines: 2),
            const SizedBox(height: 8),
            TextField(controller: url, decoration: const InputDecoration(labelText: '\u0631\u0627\u0628\u0637 (\u0627\u062e\u062a\u064a\u0627\u0631\u064a)', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('\u0625\u0644\u063a\u0627\u0621')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('\u062d\u0641\u0638')),
        ],
      ),
    );

    if (ok != true) return;
    if (title.text.trim().isEmpty) return;

    try {
      await repo.addProject(
        title: title.text.trim(),
        description: desc.text.trim().isEmpty ? null : desc.text.trim(),
        url: url.text.trim().isEmpty ? null : url.text.trim(),
      );
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u062a\u0645\u062a \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0645\u0634\u0631\u0648\u0639 \u2705')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u0641\u0634\u0644 \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0645\u0634\u0631\u0648\u0639')));
    }
  }

  Future<void> addCertificate() async {
    final title = TextEditingController();
    final issuer = TextEditingController();
    final url = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('\u0625\u0636\u0627\u0641\u0629 \u0634\u0647\u0627\u062f\u0629'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: '\u0627\u0633\u0645 \u0627\u0644\u0634\u0647\u0627\u062f\u0629', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: issuer, decoration: const InputDecoration(labelText: '\u0627\u0644\u062c\u0647\u0629 \u0627\u0644\u0645\u0627\u0646\u062d\u0629 (\u0627\u062e\u062a\u064a\u0627\u0631\u064a)', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: url, decoration: const InputDecoration(labelText: '\u0631\u0627\u0628\u0637 (\u0627\u062e\u062a\u064a\u0627\u0631\u064a)', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('\u0625\u0644\u063a\u0627\u0621')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('\u062d\u0641\u0638')),
        ],
      ),
    );

    if (ok != true) return;
    if (title.text.trim().isEmpty) return;

    try {
      await repo.addCertificate(
        title: title.text.trim(),
        issuer: issuer.text.trim().isEmpty ? null : issuer.text.trim(),
        url: url.text.trim().isEmpty ? null : url.text.trim(),
      );
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u062a\u0645\u062a \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0634\u0647\u0627\u062f\u0629 \u2705')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u0641\u0634\u0644 \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0634\u0647\u0627\u062f\u0629')));
    }
  }

  Future<void> generateCV() async {
    try {
      await repo.generateCV();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u062a\u0645 \u062a\u0648\u0644\u064a\u062f CV \u2705')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('\u0641\u0634\u0644 \u062a\u0648\u0644\u064a\u062f CV')));
    }
  }

  Future<({List<int> bytes, String name})?> _pickFile({List<String>? allowedExtensions}) async {
    final res = await FilePicker.platform.pickFiles(
      withData: true,
      allowMultiple: false,
      type: allowedExtensions == null ? FileType.any : FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (res == null || res.files.isEmpty) return null;
    final f = res.files.single;
    final bytes = f.bytes;
    if (bytes == null) return null;
    return (bytes: bytes, name: f.name);
  }

  Future<void> uploadCvPdf() async {
    try {
      final picked = await _pickFile(allowedExtensions: ['pdf']);
      if (picked == null) return;
      final url = await repo.uploadCvPdf(bytes: picked.bytes, fileName: picked.name);
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم رفع CV ✅\n$url')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل رفع CV')));
    }
  }

  Future<void> downloadFile(String url, {String filename = 'cv.pdf'}) async {
    try {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/$filename';
      await repo.api.dio.download(url, path);
      await OpenFilex.open(path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تنزيل الملف')));
    }
  }

  Future<void> sharePublicCV() async {
    try {
      final res = await repo.shareCV();
      final url = res['publicUrl']?.toString();
      if (url == null || url.isEmpty) return;
      await Share.share('رابط السيرة الذاتية:\n$url');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إنشاء رابط مشاركة')));
    }
  }

  Future<void> uploadCertificateFile() async {
    final title = TextEditingController();
    final issuer = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('رفع شهادة (ملف)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: const InputDecoration(labelText: 'اسم الشهادة', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: issuer,
              decoration: const InputDecoration(labelText: 'الجهة المانحة (اختياري)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            const Text('بعد الضغط على (اختيار ملف) اختر ملف الشهادة من جهازك.'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('اختيار ملف')),
        ],
      ),
    );

    if (ok != true) return;
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسم الشهادة أولاً')));
      return;
    }

    try {
      final picked = await _pickFile();
      if (picked == null) return;
      final url = await repo.uploadCertificateFile(
        title: title.text.trim(),
        issuer: issuer.text.trim().isEmpty ? null : issuer.text.trim(),
        bytes: picked.bytes,
        fileName: picked.name,
      );
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم رفع الشهادة ✅\n$url')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل رفع الشهادة')));
    }

  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (err != null) return Center(child: Text(err!, style: const TextStyle(color: Colors.red)));

    final projects = (profile?['projects'] as List? ?? []);
    final certs = (profile?['certificates'] as List? ?? []);

    String? cvPdfUrl;
    final cv = profile?['cvProfile'];
    if (cv is Map && cv['content'] is Map) {
      final c = (cv['content'] as Map);
      cvPdfUrl = (c['pdfUrl'] ?? c['url'])?.toString();
    }

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text('\u0645\u0644\u0641\u064a \u0627\u0644\u0645\u0647\u0646\u064a', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(controller: majorCtrl, decoration: const InputDecoration(labelText: '\u0627\u0644\u062a\u062e\u0635\u0635', border: OutlineInputBorder())),
                  const SizedBox(height: 8),
                  TextField(controller: levelCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '\u0627\u0644\u0645\u0633\u062a\u0648\u0649', border: OutlineInputBorder())),
                  const SizedBox(height: 8),
                  TextField(controller: bioCtrl, maxLines: 3, decoration: const InputDecoration(labelText: '\u0646\u0628\u0630\u0629', border: OutlineInputBorder())),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: saveProfile, child: const Text('\u062d\u0641\u0638')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('\u0627\u0644\u0645\u0634\u0627\u0631\u064a\u0639', style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton.icon(onPressed: addProject, icon: const Icon(Icons.add), label: const Text('\u0625\u0636\u0627\u0641\u0629')),
            ],
          ),
          ...projects.map((p) => Card(
                child: ListTile(
                  title: Text(p['title']?.toString() ?? ''),
                  subtitle: Text((p['description'] ?? p['url'] ?? '').toString()),
                ),
              )),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('\u0627\u0644\u0634\u0647\u0627\u062f\u0627\u062a', style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton.icon(onPressed: uploadCertificateFile, icon: const Icon(Icons.upload_file), label: const Text('رفع ملف')),
              TextButton.icon(onPressed: addCertificate, icon: const Icon(Icons.add), label: const Text('\u0625\u0636\u0627\u0641\u0629')),
            ],
          ),
          ...certs.map((c) => Card(
                child: ListTile(
                  title: Text(c['title']?.toString() ?? ''),
                  subtitle: Text((c['issuer'] ?? c['url'] ?? '').toString()),
                ),
              )),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('CV', style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton.icon(onPressed: uploadCvPdf, icon: const Icon(Icons.upload_file), label: const Text('رفع PDF')),
              if (cvPdfUrl != null && cvPdfUrl!.isNotEmpty) ...[
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: () => downloadFile(cvPdfUrl!, filename: 'cv.pdf'),
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('تنزيل'),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: sharePublicCV,
                  icon: const Icon(Icons.link),
                  label: const Text('مشاركة'),
                ),
              ],
              FilledButton(onPressed: generateCV, child: const Text('\u062a\u0648\u0644\u064a\u062f')),
            ],
          ),
        ],
      ),
    );
  }
}
