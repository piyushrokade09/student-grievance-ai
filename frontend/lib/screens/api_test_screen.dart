import 'package:flutter/material.dart';

import '../services/api_service.dart';

class ApiTestScreen extends StatefulWidget {
  const ApiTestScreen({super.key});

  @override
  State<ApiTestScreen> createState() => _ApiTestScreenState();
}

class _ApiTestScreenState extends State<ApiTestScreen> {
  String result = 'Loading...';

  @override
  void initState() {
    super.initState();
    loadGrievances();
  }

  Future<void> loadGrievances() async {
    try {
      final grievances = await ApiService.getStudentGrievances();

      setState(() {
        result =
            'Found ${grievances.length} grievance(s)\n\n'
            '${grievances.toString()}';
      });
    } catch (e) {
      setState(() {
        result = 'Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Test')),
      body: Padding(padding: const EdgeInsets.all(20), child: Text(result)),
    );
  }
}
