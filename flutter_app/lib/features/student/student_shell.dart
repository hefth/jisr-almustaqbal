import 'package:flutter/material.dart';

import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';
import 'tabs/skills_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/academic_journey_tab.dart';
import 'tabs/opportunities_tab.dart';
import 'tabs/notifications_tab.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key, required this.api, required this.tokens});
  final ApiClient api;
  final TokenStorage tokens;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      AcademicJourneyTab(api: widget.api),
      SkillsTab(api: widget.api),
      ProfileTab(api: widget.api),
      OpportunitiesTab(api: widget.api),
      StudentNotificationsTab(api: widget.api),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('\u0648\u0627\u062c\u0647\u0629 \u0627\u0644\u0637\u0627\u0644\u0628')),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.school_outlined), label: '\u0631\u062d\u0644\u062a\u064a'),
          NavigationDestination(icon: Icon(Icons.auto_graph), label: '\u0645\u0647\u0627\u0631\u0627\u062a\u064a'),
          NavigationDestination(icon: Icon(Icons.badge_outlined), label: '\u0645\u0644\u0641\u064a'),
          NavigationDestination(icon: Icon(Icons.work_outline), label: '\u0627\u0644\u0641\u0631\u0635'),
          NavigationDestination(icon: Icon(Icons.notifications_none), label: '\u062a\u0646\u0628\u064a\u0647\u0627\u062a'),
        ],
      ),
    );
  }
}
