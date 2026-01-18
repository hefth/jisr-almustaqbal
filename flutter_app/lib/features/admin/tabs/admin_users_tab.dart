import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';

class AdminUsersTab extends StatelessWidget {
  const AdminUsersTab({super.key, required this.api});
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          '\u0625\u062f\u0627\u0631\u0629 \u0627\u0644\u0645\u0633\u062a\u062e\u062f\u0645\u064a\u0646',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
