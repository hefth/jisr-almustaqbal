import 'package:flutter/material.dart';

import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';
import 'tabs/company_feedback_tab.dart';
import 'tabs/company_opportunities_tab.dart';
import 'tabs/company_applications_tab.dart';
import 'tabs/company_reports_tab.dart';

class CompanyShell extends StatefulWidget {
  const CompanyShell({super.key, required this.api, required this.tokens});
  final ApiClient api;
  final TokenStorage tokens;

  @override
  State<CompanyShell> createState() => _CompanyShellState();
}

class _CompanyShellState extends State<CompanyShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      CompanyOpportunitiesTab(api: widget.api),
      CompanyApplicationsTab(api: widget.api),
      CompanyReportsTab(api: widget.api),
      CompanyFeedbackTab(api: widget.api),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('\u0648\u0627\u062c\u0647\u0629 \u0627\u0644\u0634\u0631\u0643\u0629')),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.work_outline), label: '\u0641\u0631\u0635\u064a'),
          NavigationDestination(icon: Icon(Icons.inbox_outlined), label: '\u0627\u0644\u0637\u0644\u0628\u0627\u062a'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), label: '\u062a\u0642\u0627\u0631\u064a\u0631'),
          NavigationDestination(icon: Icon(Icons.rate_review_outlined), label: '\u062a\u0642\u064a\u064a\u0645 \u0627\u0644\u0645\u0646\u0647\u062c'),
        ],
      ),
    );
  }
}
