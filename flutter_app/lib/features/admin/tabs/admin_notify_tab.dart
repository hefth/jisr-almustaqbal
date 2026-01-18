import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';

class AdminNotifyTab extends StatelessWidget {
  const AdminNotifyTab({super.key, required this.api});
  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          '\u0625\u0631\u0633\u0627\u0644 \u0625\u0634\u0639\u0627\u0631\u0627\u062a \u0639\u0627\u0645\u0629',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
