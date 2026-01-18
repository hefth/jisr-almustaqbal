import 'package:flutter/material.dart';

import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';
import 'tabs/admin_audit_tab.dart';
import 'tabs/admin_dashboard_tab.dart';
import 'tabs/admin_monitor_tab.dart';
import 'tabs/admin_notify_tab.dart';
import 'tabs/admin_users_tab.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.api, required this.tokens});
  final ApiClient api;
  final TokenStorage tokens;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboardTab(api: widget.api),
      AdminUsersTab(api: widget.api),
      AdminMonitorTab(api: widget.api),
      AdminNotifyTab(api: widget.api),
      AdminAuditTab(api: widget.api),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('لوحة المشرف')),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'لوحة'),
          NavigationDestination(icon: Icon(Icons.people_alt_outlined), label: 'المستخدمون'),
          NavigationDestination(icon: Icon(Icons.visibility_outlined), label: 'مراقبة'),
          NavigationDestination(icon: Icon(Icons.notifications_active_outlined), label: 'إشعارات'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'السجل'),
        ],
      ),
    );
  }
}
