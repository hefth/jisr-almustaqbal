import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../repo/student_repo.dart';

class SkillsTab extends StatefulWidget {
  const SkillsTab({super.key, required this.api});
  final ApiClient api;

  @override
  State<SkillsTab> createState() => _SkillsTabState();
}

class _SkillsTabState extends State<SkillsTab> {
  late final StudentRepo repo;
  bool loading = true;
  String? err;
  List<Map<String, dynamic>> skills = [];
  List<Map<String, dynamic>> rec = [];

  @override
  void initState() {
    super.initState();
    repo = StudentRepo(widget.api);
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; err = null; });
    try {
      skills = await repo.getMySkills();
      rec = await repo.recommendations();
    } catch (_) {
      err = '\u062a\u0639\u0630\u0631 \u062a\u062d\u0645\u064a\u0644 \u0627\u0644\u0645\u0647\u0627\u0631\u0627\u062a.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  int _readLevel(Map<String, dynamic> ss) {
    final v = ss['selfLevel'] ?? ss['level'] ?? 0;
    return (v as num).toInt();
  }

  Future<void> changeLevel(int skillId, int newLevel) async {
    try {
      await repo.selfAssessSkill(skillId, newLevel);
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('\u062a\u0645 \u062d\u0641\u0638 \u0627\u0644\u062a\u0642\u064a\u064a\u0645 \u2705')),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('\u0641\u0634\u0644 \u062d\u0641\u0638 \u0627\u0644\u062a\u0642\u064a\u064a\u0645')),
      );
    }
  }

  Future<void> setEvidence(int skillId) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('\u0625\u0636\u0627\u0641\u0629 \u062f\u0644\u064a\u0644 (\u0631\u0627\u0628\u0637)'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(
            hintText: 'GitHub / Link ...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('\u0625\u0644\u063a\u0627\u0621')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('\u062d\u0641\u0638')),
        ],
      ),
    );

    if (ok != true) return;
    final url = c.text.trim();
    if (url.isEmpty) return;

    try {
      await repo.updateSkillEvidence(skillId, url);
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('\u062a\u0645 \u062d\u0641\u0638 \u0627\u0644\u062f\u0644\u064a\u0644 \u2705')),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('\u0641\u0634\u0644 \u062d\u0641\u0638 \u0627\u0644\u062f\u0644\u064a\u0644')),
      );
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
          const Text('\u0645\u0647\u0627\u0631\u0627\u062a\u064a \u0627\u0644\u062a\u0637\u0648\u064a\u0631\u064a\u0629', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (rec.isNotEmpty) ...[
            const Text('\u062a\u0648\u0635\u064a\u0627\u062a (\u062d\u0633\u0628 \u0627\u0644\u0633\u0648\u0642)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: rec.take(12).map((r) => Chip(label: Text(r['name']?.toString() ?? ''))).toList(),
            ),
            const SizedBox(height: 16),
          ],
          const Text('\u0642\u0627\u0626\u0645\u0629 \u0627\u0644\u0645\u0647\u0627\u0631\u0627\u062a', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (skills.isEmpty) const Text('\u0644\u0627 \u062a\u0648\u062c\u062f \u0645\u0647\u0627\u0631\u0627\u062a \u0645\u0633\u062c\u0644\u0629 \u0628\u0639\u062f.'),
          ...skills.map((ss) {
            final skill = (ss['skill'] as Map?)?.cast<String, dynamic>() ?? {};
            final name = skill['name']?.toString() ?? '';
            final level = _readLevel(ss);
            final evidence = ss['evidenceUrl']?.toString();
            final skillId = (ss['skillId'] as num).toInt();

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('\u0627\u0644\u062a\u0642\u064a\u064a\u0645: '),
                        Expanded(
                          child: Slider(
                            value: level.toDouble(),
                            min: 0,
                            max: 5,
                            divisions: 5,
                            label: '$level/5',
                            onChanged: (v) => changeLevel(skillId, v.round()),
                          ),
                        ),
                        Text('$level/5'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (evidence == null || evidence.isEmpty)
                                ? '\u0644\u0627 \u064a\u0648\u062c\u062f \u062f\u0644\u064a\u0644'
                                : '\u0627\u0644\u062f\u0644\u064a\u0644: $evidence',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () => setEvidence(skillId),
                          child: const Text('\u062a\u0639\u062f\u064a\u0644 \u0627\u0644\u062f\u0644\u064a\u0644'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
