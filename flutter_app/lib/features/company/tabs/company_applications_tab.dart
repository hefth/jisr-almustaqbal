import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/company_repo.dart';
import '../ui/student_detail_page.dart';

class CompanyApplicationsTab extends StatefulWidget {
  const CompanyApplicationsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<CompanyApplicationsTab> createState() => _CompanyApplicationsTabState();
}

class _CompanyApplicationsTabState extends State<CompanyApplicationsTab> {
  late final CompanyRepo repo;

  final _scroll = ScrollController();

  bool loading = true;
  bool loadingMore = false;
  String? err;

  int page = 1;
  int limit = 20;
  int total = 0;
  final List<Map<String, dynamic>> items = [];

  String? statusFilter;
  final qCtrl = TextEditingController();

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
    qCtrl.dispose();
    super.dispose();
  }

  @override
  void dispose() {
    _scroll.dispose();
    qCtrl.dispose();
    super.dispose();
  }

  bool get hasMore => items.length < total;

  Future<void> load({required bool reset}) async {
    setState(() {
      err = null;
      if (reset) {
        loading = true;
        page = 1;
        items.clear();
      }
    });
    try {
      final res = await repo.applicationsPaged(
        page: page,
        limit: limit,
        status: statusFilter,
        q: qCtrl.text,
      );
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      items.addAll(newItems);
    } catch (_) {
      err = 'تعذر تحميل الطلبات';
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore) return;
    setState(() => loadingMore = true);
    page += 1;
    try {
      final res = await repo.applicationsPaged(
        page: page,
        limit: limit,
        status: statusFilter,
        q: qCtrl.text,
      );
      total = (res['total'] as num).toInt();
      final newItems = (res['items'] as List).cast<Map<String, dynamic>>();
      items.addAll(newItems);
    } catch (_) {
      page -= 1;
    } finally {
      setState(() => loadingMore = false);
    }
  }

  Future<void> openStudent(int studentId) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StudentDetailPage(api: widget.api, studentId: studentId)),
    );
  }

  Future<void> setStatus(int appId, String status) async {
    try {
      await repo.setApplicationStatus(appId, status);
      await load(reset: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث الحالة ✅')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل تحديث الحالة')));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget skeleton() => Column(
      children: List.generate(6, (i) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: _AppSkeletonCard(),
      )),
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              const Text('الطلبات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => load(reset: true), icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: qCtrl,
                  decoration: const InputDecoration(
                    labelText: 'بحث بالاسم/البريد',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (_) => load(reset: true),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 160,
                child: DropdownButtonFormField<String?>(
                  value: statusFilter,
                  decoration: const InputDecoration(labelText: 'الحالة', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem<String?>(value: null, child: Text('الكل')),
                    DropdownMenuItem(value: 'SUBMITTED', child: Text('مقدم')),
                    DropdownMenuItem(value: 'REVIEWED', child: Text('مراجعة')),
                    DropdownMenuItem(value: 'ACCEPTED', child: Text('قبول')),
                    DropdownMenuItem(value: 'REJECTED', child: Text('رفض')),
                  ],
                  onChanged: (v) {
                    setState(() => statusFilter = v);
                    load(reset: true);
                  },
                ),
              ),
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
                            Icon(Icons.inbox_outlined, size: 44, color: Colors.black38),
                            SizedBox(height: 8),
                            Center(child: Text('لا توجد طلبات مطابقة.')),
                          ],
                        )
                      : ListView.separated(
                          controller: _scroll,
                          itemCount: items.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            if (i == items.length) {
                              // footer
                              if (loadingMore) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Center(child: Text(hasMore ? 'اسحب للأسفل للتحميل...' : 'تم عرض كل النتائج')),
                              );
                            }

                            final a = items[i];
                            final appId = (a['id'] as num).toInt();
                            final status = a['status']?.toString() ?? 'SUBMITTED';
                            final score = a['matchScore']?.toString() ?? '0';
                            final opp = (a['opportunity'] as Map?) ?? {};
                            final st = (a['student'] as Map?) ?? {};
                            final stUser = (st['user'] as Map?) ?? {};
                            final studentId = (st['id'] as num).toInt();

                            return Card(
                              child: InkWell(
                                onTap: () => openStudent(studentId),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opp['title']?.toString() ?? 'فرصة',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 6),
                                      Text('الطالب: ${stUser['name'] ?? ''} • التطابق: $score%'),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Text('الحالة: $status'),
                                          const Spacer(),
                                          PopupMenuButton<String>(
                                            onSelected: (s) => setStatus(appId, s),
                                            itemBuilder: (_) => const [
                                              PopupMenuItem(value: 'REVIEWED', child: Text('مراجعة')),
                                              PopupMenuItem(value: 'ACCEPTED', child: Text('قبول')),
                                              PopupMenuItem(value: 'REJECTED', child: Text('رفض')),
                                            ],
                                            child: const Padding(
                                              padding: EdgeInsets.all(8.0),
                                              child: Row(
                                                children: [
                                                  Icon(Icons.edit_outlined),
                                                  SizedBox(width: 6),
                                                  Text('تغيير الحالة'),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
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

class _AppSkeletonCard extends StatelessWidget {
  const _AppSkeletonCard();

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
            _SkeletonLine(widthFactor: 0.85),
            SizedBox(height: 8),
            _SkeletonLine(widthFactor: 0.35),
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
