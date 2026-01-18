import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/university_repo.dart';

class UniversityStudentsTab extends StatefulWidget {
  const UniversityStudentsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<UniversityStudentsTab> createState() => _UniversityStudentsTabState();
}

class _UniversityStudentsTabState extends State<UniversityStudentsTab> {
  late final UniversityRepo repo;
  final _scroll = ScrollController();
  final _qCtrl = TextEditingController();

  bool loading = true;
  bool loadingMore = false;
  String? err;

  int page = 1;
  final int limit = 20;
  int total = 0;
  final List<Map<String, dynamic>> students = [];

  @override
  void initState() {
    super.initState();
    repo = UniversityRepo(widget.api);
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 280) {
        loadMore();
      }
    });
    load(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _qCtrl.dispose();
    super.dispose();
  }

  bool get hasMore => students.length < total;

  Future<void> load({required bool reset}) async {
    setState(() {
      err = null;
      if (reset) {
        loading = true;
        page = 1;
        total = 0;
        students.clear();
      }
    });
    try {
      final res = await repo.listStudentsPaged(page: page, limit: limit, q: _qCtrl.text);
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      students.addAll(newItems);
    } catch (_) {
      err = 'تعذر تحميل الطلاب';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    setState(() => loadingMore = true);
    page += 1;
    try {
      final res = await repo.listStudentsPaged(page: page, limit: limit, q: _qCtrl.text);
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      students.addAll(newItems);
    } catch (_) {
      page -= 1;
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  Future<void> _openStudent(Map<String, dynamic> st) async {
    final studentId = (st['id'] as num).toInt();
    Map<String, dynamic>? profile;
    bool pLoading = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        Future<void> fetch() async {
          try {
            profile = await repo.studentProfile(studentId);
          } finally {
            pLoading = false;
            if (ctx.mounted) (ctx as Element).markNeedsBuild();
          }
        }

        fetch();

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final user = (st['user'] as Map?) ?? {};
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.85,
                child: Column(
                  children: [
                    ListTile(
                      title: Text(user['name']?.toString() ?? 'طالب'),
                      subtitle: Text(user['email']?.toString() ?? ''),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const Divider(height: 1),
                    if (pLoading)
                      const LinearProgressIndicator()
                    else ...[
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(12),
                          children: [
                            Card(
                              child: ListTile(
                                title: const Text('بيانات أكاديمية'),
                                subtitle: Text(
                                  'التخصص: ${profile?['major'] ?? '—'}\nالمستوى: ${profile?['level'] ?? '—'}',
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text('المهارات', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            ...(((profile?['skills'] as List?) ?? []).cast<Map<String, dynamic>>()).take(20).map((s) {
                              final sk = (s['skill'] as Map?) ?? {};
                              return ListTile(
                                dense: true,
                                title: Text(sk['name']?.toString() ?? ''),
                                trailing: Text('${s['selfLevel'] ?? 0}/5'),
                              );
                            }),
                            const SizedBox(height: 8),
                            const Text('المشاريع', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            ...(((profile?['projects'] as List?) ?? []).cast<Map<String, dynamic>>()).take(10).map((p) {
                              return Card(
                                child: ListTile(
                                  title: Text(p['title']?.toString() ?? ''),
                                  subtitle: Text((p['url'] ?? p['description'] ?? '').toString()),
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                            const Text('الشهادات', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            ...(((profile?['certificates'] as List?) ?? []).cast<Map<String, dynamic>>()).take(10).map((c) {
                              return Card(
                                child: ListTile(
                                  title: Text(c['title']?.toString() ?? ''),
                                  subtitle: Text((c['url'] ?? c['issuer'] ?? '').toString()),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: FilledButton.icon(
                            onPressed: () async {
                              final title = TextEditingController();
                              final body = TextEditingController();
                              final ok = await showDialog<bool>(
                                context: ctx,
                                builder: (_) => AlertDialog(
                                  title: const Text('إرسال تنبيه للطالب'),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: title,
                                        decoration: const InputDecoration(labelText: 'العنوان', border: OutlineInputBorder()),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: body,
                                        decoration: const InputDecoration(labelText: 'المحتوى', border: OutlineInputBorder()),
                                        maxLines: 3,
                                      ),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(_, false), child: const Text('إلغاء')),
                                    FilledButton(onPressed: () => Navigator.pop(_, true), child: const Text('إرسال')),
                                  ],
                                ),
                              );
                              if (ok != true) return;
                              try {
                                await repo.notifyStudent(
                                  studentId: studentId,
                                  title: title.text.trim(),
                                  body: body.text.trim(),
                                );
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الإرسال ✅')));
                              } catch (_) {
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل الإرسال')));
                              }
                            },
                            icon: const Icon(Icons.notifications_active_outlined),
                            label: const Text('تنبيه الطالب'),
                          ),
                        ),
                      )
                    ]
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget skeleton() => Column(
      children: List.generate(6, (i) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: _StudentSkeletonCard(),
      )),
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              const Text('طلاب الكلية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => load(reset: true), icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _qCtrl,
            decoration: const InputDecoration(
              labelText: 'بحث بالاسم/البريد',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (_) => load(reset: true),
          ),
          const SizedBox(height: 8),
          if (loading) const LinearProgressIndicator(),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(child: Text(err!, style: const TextStyle(color: Colors.red))),
                  TextButton(onPressed: () => load(reset: true), child: const Text('إعادة المحاولة')),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => load(reset: true),
              child: loading && students.isEmpty
                  ? ListView(padding: const EdgeInsets.only(top: 4), children: [skeleton()])
                  : students.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            Icon(Icons.person_search_outlined, size: 44, color: Colors.black38),
                            SizedBox(height: 8),
                            Center(child: Text('لا توجد نتائج مطابقة.')),
                          ],
                        )
                      : ListView.separated(
                          controller: _scroll,
                          itemCount: students.length + (hasMore ? 1 : 0),
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            if (i == students.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: loadingMore
                                      ? const CircularProgressIndicator()
                                      : TextButton(onPressed: loadMore, child: const Text('تحميل المزيد')),
                                ),
                              );
                            }

                            final s = students[i];
                            final user = (s['user'] as Map?) ?? {};
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.person_outline),
                                title: Text(user['name']?.toString() ?? '—'),
                                subtitle: Text('${user['email'] ?? ''} • تخصص: ${s['major'] ?? '—'} • مستوى: ${s['level'] ?? '—'}'),
                                onTap: () => _openStudent(s),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentSkeletonCard extends StatelessWidget {
  const _StudentSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: const [
            CircleAvatar(backgroundColor: Colors.black12, radius: 18),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonLine(widthFactor: 0.55),
                  SizedBox(height: 8),
                  _SkeletonLine(widthFactor: 0.85),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.widthFactor});
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width * widthFactor;
    return Container(
      width: w,
      height: 12,
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
