import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';

class AdminMonitorTab extends StatelessWidget {
  const AdminMonitorTab({super.key, required this.api});
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          '\u0645\u0631\u0627\u0642\u0628\u0629 \u0627\u0644\u0646\u0638\u0627\u0645',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
