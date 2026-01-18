import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/company_repo.dart';

class CompanyOpportunitiesTab extends StatefulWidget {
  const CompanyOpportunitiesTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<CompanyOpportunitiesTab> createState() => _CompanyOpportunitiesTabState();
}

class _CompanyOpportunitiesTabState extends State<CompanyOpportunitiesTab> {
  late final CompanyRepo repo;

  final _scroll = ScrollController();
  final _qCtrl = TextEditingController();

  bool loading = true;
  bool loadingMore = false;
  String? err;

  int page = 1;
  final int limit = 20;
  int total = 0;
  bool? isActiveFilter;

  final List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    repo = CompanyRepo(widget.api);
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

  bool get hasMore => items.length < total;

  Future<void> load({required bool reset}) async {
    setState(() {
      err = null;
      if (reset) {
        loading = true;
        page = 1;
        total = 0;
        items.clear();
      }
    });
    try {
      final res = await repo.myOpportunitiesPaged(
        page: page,
        limit: limit,
        q: _qCtrl.text,
        isActive: isActiveFilter,
      );
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      items.addAll(newItems);
    } catch (_) {
      err = 'تعذر تحميل الفرص';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    setState(() => loadingMore = true);
    page += 1;
    try {
      final res = await repo.myOpportunitiesPaged(
        page: page,
        limit: limit,
        q: _qCtrl.text,
        isActive: isActiveFilter,
      );
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      items.addAll(newItems);
    } catch (_) {
      page -= 1;
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  Future<void> create() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    final city = TextEditingController();
    final type = TextEditingController();

    List<Map<String, dynamic>> catalog = [];
    List<int> selected = [];

    Future<void> pickSkills(StateSetter setStateDialog) async {
      if (catalog.isEmpty) {
        catalog = await repo.listSkills();
      }

      final tmp = Set<int>.from(selected);
      final okPick = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('اختيار المهارات المطلوبة'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: catalog.map((s) {
                final id = (s['id'] as num).toInt();
                return CheckboxListTile(
                  value: tmp.contains(id),
                  onChanged: (v) {
                    if (v == true) {
                      tmp.add(id);
                    } else {
                      tmp.remove(id);
                    }
                    (context as Element).markNeedsBuild();
                  },
                  title: Text(s['name']?.toString() ?? ''),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('اعتماد')),
          ],
        ),
      );

      if (okPick == true) {
        setStateDialog(() => selected = tmp.toList()..sort());
      }
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('إضافة فرصة'),
            content: SingleChildScrollView(
              child: Column(
                children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'عنوان', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: desc,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'وصف', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: city,
                decoration: const InputDecoration(labelText: 'المدينة (اختياري)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: type,
                decoration: const InputDecoration(labelText: 'النوع (تدريب/وظيفة...)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(child: Text('المهارات المطلوبة (اختياري)')),
                  TextButton(
                    onPressed: () => pickSkills(setStateDialog),
                    child: const Text('اختيار'),
                  ),
                ],
              ),
              if (selected.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: selected
                      .map((id) {
                        final s = catalog.firstWhere((x) => (x['id'] as num).toInt() == id, orElse: () => {'name': '$id'});
                        return Chip(label: Text(s['name']?.toString() ?? '$id'));
                      })
                      .toList(),
                ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
            ],
          );
        },
      ),
    );

    if (ok != true) return;

    try {
      await repo.createOpportunity(
        title: title.text.trim(),
        description: desc.text.trim(),
        city: city.text.trim().isEmpty ? null : city.text.trim(),
        type: type.text.trim().isEmpty ? null : type.text.trim(),
        skillIds: selected.isEmpty ? null : selected,
      );
      await load(reset: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة الفرصة ✅')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل إضافة الفرصة')));
    }
  }

  Future<void> toggle(int id) async {
    try {
      await repo.toggleOpportunity(id);
      await load(reset: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل تحديث حالة الفرصة')));
    }
  }

  Future<void> remove(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف الفرصة'),
        content: const Text('هل أنت متأكد من الحذف؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await repo.deleteOpportunity(id);
      await load(reset: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل حذف الفرصة')));
    }
  }

  Future<void> editSkills(Map<String, dynamic> opp) async {
    final oppId = (opp['id'] as num).toInt();
    final current = (opp['skills'] as List? ?? [])
        .map((x) => (x['skillId'] as num).toInt())
        .toSet();

    final catalog = await repo.listSkills();
    final tmp = Set<int>.from(current);

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تعديل مهارات الفرصة'),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: catalog.map((s) {
              final id = (s['id'] as num).toInt();
              return CheckboxListTile(
                value: tmp.contains(id),
                onChanged: (v) {
                  if (v == true) tmp.add(id); else tmp.remove(id);
                  (context as Element).markNeedsBuild();
                },
                title: Text(s['name']?.toString() ?? ''),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await repo.updateOpportunitySkills(
        oppId,
        tmp.map((id) => {'skillId': id, 'weight': 1}).toList(),
      );
      await load(reset: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث المهارات ✅')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل تحديث المهارات')));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget skeleton() => Column(
      children: List.generate(6, (i) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: _OppSkeletonCard(),
      )),
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              const Text('فرصي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => load(reset: true), icon: const Icon(Icons.refresh)),
              FilledButton.icon(onPressed: create, icon: const Icon(Icons.add), label: const Text('إضافة')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qCtrl,
                  decoration: const InputDecoration(
                    labelText: 'بحث بالفرص',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (_) => load(reset: true),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 160,
                child: DropdownButtonFormField<bool?>(
                  value: isActiveFilter,
                  decoration: const InputDecoration(labelText: 'الحالة', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem<bool?>(value: null, child: Text('الكل')),
                    DropdownMenuItem<bool?>(value: true, child: Text('نشطة')),
                    DropdownMenuItem<bool?>(value: false, child: Text('موقوفة')),
                  ],
                  onChanged: (v) {
                    setState(() => isActiveFilter = v);
                    load(reset: true);
                  },
                ),
              )
            ],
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
              child: loading && items.isEmpty
                  ? ListView(padding: const EdgeInsets.only(top: 4), children: [skeleton()])
                  : items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            Icon(Icons.work_outline, size: 44, color: Colors.black38),
                            SizedBox(height: 8),
                            Center(child: Text('لا توجد فرص مطابقة لبحثك.')),
                          ],
                        )
                      : ListView.separated(
                          controller: _scroll,
                          itemCount: items.length + (hasMore ? 1 : 0),
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            if (i == items.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: loadingMore
                                      ? const CircularProgressIndicator()
                                      : TextButton(onPressed: loadMore, child: const Text('تحميل المزيد')),
                                ),
                              );
                            }

                            final o = items[i];
                            final id = (o['id'] as num).toInt();
                            final active = (o['isActive'] as bool?) ?? true;

                            return Card(
                              child: ListTile(
                                title: Text(o['title']?.toString() ?? ''),
                                subtitle: Text(
                                  '${o['city'] ?? ''} • ${o['type'] ?? ''} • ${active ? 'نشطة' : 'موقوفة'}'
                                  '${((o['skills'] as List? ?? []).isNotEmpty) ? '\nمهارات: ' + (o['skills'] as List).map((x) => ((x['skill'] as Map?)?['name'] ?? '').toString()).where((n) => n.isNotEmpty).take(6).join('، ') : ''}',
                                ),
                                trailing: Wrap(
                                  spacing: 6,
                                  children: [
                                    IconButton(
                                      onPressed: () => editSkills(o),
                                      icon: const Icon(Icons.auto_awesome_motion_outlined),
                                      tooltip: 'المهارات',
                                    ),
                                    TextButton(onPressed: () => toggle(id), child: Text(active ? 'إيقاف' : 'تفعيل')),
                                    IconButton(onPressed: () => remove(id), icon: const Icon(Icons.delete_outline)),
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

class _OppSkeletonCard extends StatelessWidget {
  const _OppSkeletonCard();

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
            _SkeletonLine(widthFactor: 0.9),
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
