import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/university_repo.dart';

class UniversityCoursesTab extends StatefulWidget {
  const UniversityCoursesTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<UniversityCoursesTab> createState() => _UniversityCoursesTabState();
}

class _UniversityCoursesTabState extends State<UniversityCoursesTab> {
  late final UniversityRepo repo;
  final _scroll = ScrollController();
  final _qCtrl = TextEditingController();

  bool loading = true;
  bool loadingMore = false;
  String? err;

  int page = 1;
  final int limit = 20;
  int total = 0;

  final List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> outcomes = [];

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

  bool get hasMore => courses.length < total;

  Future<void> load({required bool reset}) async {
    setState(() {
      err = null;
      if (reset) {
        loading = true;
        page = 1;
        total = 0;
        courses.clear();
      }
    });
    try {
      // outcomes catalog is needed for managing course outcomes
      outcomes = await repo.listOutcomes();

      final res = await repo.listCoursesPaged(page: page, limit: limit, q: _qCtrl.text);
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      courses.addAll(newItems);
    } catch (_) {
      err = 'تعذر تحميل البيانات';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    setState(() => loadingMore = true);
    page += 1;
    try {
      final res = await repo.listCoursesPaged(page: page, limit: limit, q: _qCtrl.text);
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      courses.addAll(newItems);
    } catch (_) {
      page -= 1;
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  Future<void> _addOrEditCourse({Map<String, dynamic>? course}) async {
    final title = TextEditingController(text: course?['title']?.toString() ?? '');
    final code = TextEditingController(text: course?['code']?.toString() ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(course == null ? 'إضافة مقرر' : 'تعديل مقرر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: const InputDecoration(labelText: 'اسم المقرر', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: code,
              decoration: const InputDecoration(labelText: 'الرمز (اختياري)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
        ],
      ),
    );

    if (ok != true) return;
    final t = title.text.trim();
    if (t.isEmpty) return;

    try {
      if (course == null) {
        await repo.createCourse(title: t, code: code.text.trim().isEmpty ? null : code.text.trim());
      } else {
        await repo.updateCourse(
          (course['id'] as num).toInt(),
          title: t,
          code: code.text.trim().isEmpty ? null : code.text.trim(),
        );
      }
      await load(reset: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحفظ ✅')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل الحفظ')));
    }
  }

  Future<void> _deleteCourse(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف المقرر'),
        content: const Text('هل تريد حذف المقرر نهائيًا؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await repo.deleteCourse(id);
      await load(reset: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحذف ✅')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل الحذف')));
    }
  }

  Future<void> _manageOutcomes(Map<String, dynamic> course) async {
    final courseId = (course['id'] as num).toInt();
    final attached = ((course['outcomes'] as List?) ?? []).cast<Map<String, dynamic>>();
    final attachedIds = attached.map((x) => (x['outcomeId'] as num).toInt()).toSet();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.8,
            child: Column(
              children: [
                ListTile(
                  title: Text('مخرجات المقرر: ${course['title']}'),
                  subtitle: const Text('اختر المخرجات لإضافتها أو إزالتها'),
                  trailing: IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () async {
                      final c = TextEditingController();
                      final ok = await showDialog<bool>(
                        context: ctx,
                        builder: (_) => AlertDialog(
                          title: const Text('إضافة مخرج تعلم جديد'),
                          content: TextField(
                            controller: c,
                            decoration: const InputDecoration(
                              labelText: 'عنوان المخرج',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(_, false), child: const Text('إلغاء')),
                            FilledButton(onPressed: () => Navigator.pop(_, true), child: const Text('حفظ')),
                          ],
                        ),
                      );
                      if (ok == true && c.text.trim().isNotEmpty) {
                        await repo.createOutcome(c.text.trim());
                        outcomes = await repo.listOutcomes();
                        if (mounted) setState(() {});
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: outcomes.length,
                    itemBuilder: (_, i) {
                      final o = outcomes[i];
                      final oid = (o['id'] as num).toInt();
                      final checked = attachedIds.contains(oid);
                      return CheckboxListTile(
                        value: checked,
                        title: Text(o['title']?.toString() ?? ''),
                        onChanged: (v) async {
                          try {
                            if (v == true) {
                              await repo.attachOutcome(courseId: courseId, outcomeId: oid);
                              attachedIds.add(oid);
                            } else {
                              await repo.detachOutcome(courseId: courseId, outcomeId: oid);
                              attachedIds.remove(oid);
                            }
                            if (mounted) setState(() {});
                          } catch (_) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل التحديث')));
                            }
                          }
                        },
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('تم'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    // reload main list
    await load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    Widget skeleton() => Column(
      children: List.generate(6, (i) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: _SkeletonCard(),
      )),
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              const Text('إدارة المقررات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => load(reset: true), icon: const Icon(Icons.refresh)),
              FilledButton.icon(
                onPressed: () => _addOrEditCourse(),
                icon: const Icon(Icons.add),
                label: const Text('إضافة'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _qCtrl,
            decoration: const InputDecoration(
              labelText: 'بحث بالمقرر',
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
              child: loading && courses.isEmpty
                  ? ListView(padding: const EdgeInsets.only(top: 4), children: [skeleton()])
                  : courses.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            Icon(Icons.menu_book_outlined, size: 44, color: Colors.black38),
                            SizedBox(height: 8),
                            Center(child: Text('لا توجد مقررات مطابقة لبحثك.')),
                          ],
                        )
                      : ListView.separated(
                          controller: _scroll,
                          itemCount: courses.length + (hasMore ? 1 : 0),
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            if (i == courses.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: loadingMore
                                      ? const CircularProgressIndicator()
                                      : TextButton(onPressed: loadMore, child: const Text('تحميل المزيد')),
                                ),
                              );
                            }

                            final c = courses[i];
                            final id = (c['id'] as num).toInt();
                            final outs = ((c['outcomes'] as List?) ?? []).length;
                            return Card(
                              child: ListTile(
                                title: Text(c['title']?.toString() ?? ''),
                                subtitle: Text('الرمز: ${c['code'] ?? '—'} • المخرجات: $outs'),
                                onTap: () => _manageOutcomes(c),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'edit') _addOrEditCourse(course: c);
                                    if (v == 'delete') _deleteCourse(id);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('تعديل')),
                                    PopupMenuItem(value: 'delete', child: Text('حذف')),
                                  ],
                                ),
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

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _SkeletonLine(widthFactor: 0.65),
            SizedBox(height: 8),
            _SkeletonLine(widthFactor: 0.45),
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
