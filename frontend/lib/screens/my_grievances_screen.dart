import 'package:flutter/material.dart';
import '../services/api_service.dart';

class MyGrievancesScreen extends StatefulWidget {
  const MyGrievancesScreen({
    super.key,
  });

  @override
  State<MyGrievancesScreen> createState() => _MyGrievancesScreenState();
}

class _MyGrievancesScreenState extends State<MyGrievancesScreen> {
  List<dynamic> grievances = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadGrievances();
  }

  Future<void> loadGrievances() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      
        final data = await ApiService.getStudentGrievances();
      if (!mounted) return;

      setState(() {
        grievances = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Color getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      case 'urgent':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'submitted':
        return Colors.blue;
      case 'in progress':
        return Colors.orange;
      case 'resolved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void showGrievanceDetails(dynamic grievance) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            grievance['title'] ?? 'Grievance Details',
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Grievance ID',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  grievance['grievance_id'] ?? '-',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Category',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  grievance['category'] ?? '-',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Description',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  grievance['description'] ?? '-',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Priority',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  grievance['priority'] ?? '-',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Status',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  grievance['status'] ?? '-',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Department',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  grievance['department'] ?? 'Not assigned',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Grievances'),
        actions: [
          IconButton(
            onPressed: loadGrievances,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 50,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          'Failed to load grievances',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: loadGrievances,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : grievances.isEmpty
                  ? const Center(
                      child: Text(
                        'No grievances found.',
                        style: TextStyle(fontSize: 18),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadGrievances,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: grievances.length,
                        itemBuilder: (context, index) {
                          final grievance = grievances[index];

                          final title =
                              grievance['title'] ?? 'Untitled';
                          final category =
                              grievance['category'] ?? 'Unknown';
                          final priority =
                              grievance['priority'] ?? 'Unknown';
                          final status =
                              grievance['status'] ?? 'Unknown';
                          final grievanceId =
                              grievance['grievance_id'] ?? '-';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 14),
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.all(16),
                              leading: CircleAvatar(
                                child: const Icon(
                                  Icons.description_outlined,
                                ),
                              ),
                              title: Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Padding(
                                padding:
                                    const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('ID: $grievanceId'),
                                    Text('Category: $category'),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                getPriorityColor(
                                              priority,
                                            ).withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            priority,
                                            style: TextStyle(
                                              color:
                                                  getPriorityColor(
                                                priority,
                                              ),
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                getStatusColor(
                                              status,
                                            ).withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            status,
                                            style: TextStyle(
                                              color:
                                                  getStatusColor(
                                                status,
                                              ),
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                              onTap: () =>
                                  showGrievanceDetails(grievance),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}