import 'package:flutter/material.dart';

import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';
import 'tabs/university_courses_tab.dart';
import 'tabs/university_students_tab.dart';
import 'tabs/university_reports_tab.dart';
import 'tabs/university_notifications_tab.dart';

class UniversityShell extends StatefulWidget {
  const UniversityShell({super.key, required this.api, required this.tokens});
  final ApiClient api;
  final TokenStorage tokens;

  @override
  State<UniversityShell> createState() => _UniversityShellState();
}

class _UniversityShellState extends State<UniversityShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      UniversityCoursesTab(api: widget.api),
      UniversityStudentsTab(api: widget.api),
      UniversityReportsTab(api: widget.api),
      UniversityNotificationsTab(api: widget.api),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('واجهة الكلية')),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'المقررات'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'الطلاب'),
          NavigationDestination(icon: Icon(Icons.query_stats), label: 'تقارير'),
          NavigationDestination(icon: Icon(Icons.notifications_none), label: 'تنبيهات'),
        ],
      ),
    );
  }
}
