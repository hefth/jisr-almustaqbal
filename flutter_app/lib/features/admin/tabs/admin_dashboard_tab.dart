import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';

class AdminDashboardTab extends StatelessWidget {
  const AdminDashboardTab({super.key, required this.api});
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          '\u0644\u0648\u062d\u0629 \u0627\u0644\u0645\u0634\u0631\u0641: \u0631\u062c\u0627\u0621\u064b \u0634\u063a\u0651\u0644 \u0627\u0644\u0628\u0627\u0643-\u0625\u0646\u062f \u0644\u0625\u0638\u0647\u0627\u0631 \u0627\u0644\u0625\u062d\u0635\u0627\u0626\u064a\u0627\u062a.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
