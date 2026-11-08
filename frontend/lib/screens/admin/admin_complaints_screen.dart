
import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key});

  @override
  State<AdminComplaintsScreen> createState() =>
      _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState
    extends State<AdminComplaintsScreen> {
  List<dynamic> grievances = [];

  bool isLoading = true;
  String selectedStatus = 'All';
  String searchQuery = '';

  final List<String> statuses = [
    'All',
    'Submitted',
    'In Progress',
    'Resolved',
    'Rejected',
  ];

  @override
  void initState() {
    super.initState();
    fetchGrievances();
  }

  Future<void> fetchGrievances() async {
    if (mounted) setState(() => isLoading = true);

    try {
      final response = await ApiService.getAdminGrievances(
        status: selectedStatus == 'All' ? null : selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        grievances = response;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load grievances: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<dynamic> get filteredGrievances {
    return grievances.where((grievance) {
      final query = searchQuery.toLowerCase().trim();

      return [
        grievance['title'],
        grievance['student_id'],
        grievance['category'],
        grievance['grievance_id'],
      ].any(
        (value) => (value ?? '')
            .toString()
            .toLowerCase()
            .contains(query),
      );
    }).toList();
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'Submitted':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Resolved':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String formatDate(dynamic value) {
    if (value == null) return '-';

    try {
      final date = DateTime.parse(value.toString());

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  Future<void> updateStatus(
    String grievanceId,
    String status,
  ) async {
    try {
      await ApiService.updateGrievanceStatus(
        grievanceId: grievanceId,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Grievance status updated successfully'),
          backgroundColor: Colors.green,
        ),
      );

      await fetchGrievances();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status update failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Academic level input
  Future<String?> askAcademicLevel() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Academic Level'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Enter academic level',
              hintText: 'e.g. Undergraduate',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text.trim(),
                );
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  // Generate AI recommendation
  Future<void> generateRecommendation(
    Map<String, dynamic> grievance,
    void Function(void Function()) updateSheet,
  ) async {
    final academicLevel = await askAcademicLevel();

    if (academicLevel == null || !mounted) return;

    updateSheet(() {
      grievance['_generating'] = true;
    });

    try {
      final result =
          await ApiService.resolveExistingGrievance(
        grievanceId:
            grievance['grievance_id'].toString(),
        academicLevel: academicLevel,
      );

      if (!mounted) return;

      // Map the backend response into the fields
      // returned by the admin grievances API.
      grievance['resolution_recommendation'] =
          result['recommendation'];

      grievance['resolution_sources'] =
          result['sources'];

      grievance['resolution_academic_level'] =
          result['academic_level'];

      grievance['resolution_status'] =
          result['status'];

      grievance['resolution_updated_at'] =
          DateTime.now().toIso8601String();

      updateSheet(() {
        grievance['_generating'] = false;
      });

      await fetchGrievances();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'AI recommendation generated and saved!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      updateSheet(() {
        grievance['_generating'] = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI recommendation failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget sectionHeading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget detail(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(value?.toString() ?? '-'),
          ),
        ],
      ),
    );
  }

  List<Widget> buildResolutionSources(dynamic sources) {
    if (sources == null ||
        (sources is List && sources.isEmpty)) {
      return [
        const Text(
          'No supporting policy sources available.',
          style: TextStyle(color: Colors.grey),
        ),
      ];
    }

    if (sources is List) {
      return sources.map<Widget>((source) {
        String title = 'Policy Source';
        String content = '';

        if (source is Map) {
          title = (
            source['source'] ??
            source['filename'] ??
            source['title'] ??
            source['document'] ??
            'Policy Source'
          ).toString();

          content = (
            source['content'] ??
            source['text'] ??
            source['page_content'] ??
            ''
          ).toString();
        } else {
          title = source.toString();
        }

        return Card(
          elevation: 0,
          color: Colors.blue.withValues(alpha: 0.05),
          child: ListTile(
            leading: const Icon(
              Icons.menu_book_outlined,
              color: Colors.blue,
            ),
            title: Text(title),
            subtitle: content.isNotEmpty
                ? Text(
                    content,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
          ),
        );
      }).toList();
    }

    return [Text(sources.toString())];
  }

  // Grievance details
  void showGrievanceDetails(
    Map<String, dynamic> grievance,
  ) {
    final currentStatus =
        grievance['status']?.toString() ?? 'Submitted';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            final generating =
                grievance['_generating'] == true;

            final recommendation =
                grievance['resolution_recommendation']
                    ?.toString();

            return SafeArea(
              child: FractionallySizedBox(
                heightFactor: 0.92,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 45,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius:
                                BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      Text(
                        grievance['title']?.toString() ??
                            'Untitled Grievance',
                        style: Theme.of(context)
                            .textTheme.titleLarge
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),

                      const SizedBox(height: 12),

                      Chip(
                        label: Text(currentStatus),
                        backgroundColor:
                            getStatusColor(currentStatus)
                                .withValues(alpha: 0.12),
                        labelStyle: TextStyle(
                          color: getStatusColor(currentStatus),
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      sectionHeading(
                        'Grievance Information',
                        Icons.info_outline,
                      ),

                      detail(
                        'Grievance ID',
                        grievance['grievance_id'],
                      ),
                      detail(
                        'Student ID',
                        grievance['student_id'],
                      ),
                      detail(
                        'Category',
                        grievance['category'],
                      ),
                      detail(
                        'Priority',
                        grievance['priority'],
                      ),
                      detail(
                        'Department',
                        grievance['department'],
                      ),
                      detail(
                        'Submitted On',
                        formatDate(grievance['created_at']),
                      ),

                      const Divider(height: 30),

                      sectionHeading(
                        'Grievance Description',
                        Icons.description_outlined,
                      ),

                      Text(
                        grievance['description']?.toString() ??
                            'No description available.',
                      ),

                      const Divider(height: 30),

                      sectionHeading(
                        'AI Classification',
                        Icons.psychology_outlined,
                      ),

                      detail(
                        'AI Classified',
                        grievance['ai_classified'] == true
                            ? 'Yes'
                            : 'No',
                      ),
                      detail(
                        'AI Reason',
                        grievance['ai_reason'],
                      ),

                      const Divider(height: 30),

                      sectionHeading(
                        'AI Resolution Recommendation',
                        Icons.auto_awesome,
                      ),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.blue.withValues(alpha: 0.2),
                          ),
                        ),
                        child: generating
                            ? const Column(
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 12),
                                  Text(
                                    'Generating AI recommendation...',
                                  ),
                                ],
                              )
                            : Text(
                                recommendation != null &&
                                        recommendation.trim().isNotEmpty
                                    ? recommendation
                                    : 'No AI recommendation generated yet.',
                                style: const TextStyle(
                                  height: 1.5,
                                ),
                              ),
                      ),

                      const SizedBox(height: 14),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: generating
                              ? null
                              : () => generateRecommendation(
                                    grievance,
                                    updateSheet,
                                  ),
                          icon: generating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: Text(
                            generating
                                ? 'Generating...'
                                : recommendation != null &&
                                        recommendation.trim().isNotEmpty
                                    ? 'Regenerate AI Recommendation'
                                    : 'Generate AI Recommendation',
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      detail(
                        'Academic Level',
                        grievance['resolution_academic_level'],
                      ),
                      detail(
                        'Resolution Status',
                        grievance['resolution_status'],
                      ),
                      detail(
                        'Last Updated',
                        formatDate(
                          grievance['resolution_updated_at'],
                        ),
                      ),

                      const Divider(height: 30),

                      sectionHeading(
                        'Supporting Policy Sources',
                        Icons.menu_book_outlined,
                      ),

                      ...buildResolutionSources(
                        grievance['resolution_sources'],
                      ),

                      const Divider(height: 30),

                      sectionHeading(
                        'Admin Resolution',
                        Icons.admin_panel_settings_outlined,
                      ),

                      const Text(
                        'Update the grievance status. '
                        'Students will see the updated status '
                        'in My Grievances.',
                      ),

                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        initialValue: statuses.contains(currentStatus)
                            ? currentStatus
                            : 'Submitted',
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: 'Update Status',
                        ),
                        items: statuses
                            .where((s) => s != 'All')
                            .map(
                              (s) => DropdownMenuItem<String>(
                                value: s,
                                child: Text(s),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null &&
                              value != currentStatus) {
                            Navigator.pop(sheetContext);
                            updateStatus(
                              grievance['grievance_id'].toString(),
                              value,
                            );
                          }
                        },
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget buildStatusFilter() {
    return DropdownButtonFormField<String>(
      initialValue: selectedStatus,
      decoration: const InputDecoration(
        labelText: 'Filter by Status',
        border: OutlineInputBorder(),
      ),
      items: statuses.map((status) {
        return DropdownMenuItem<String>(
          value: status,
          child: Text(status),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() => selectedStatus = value);
        fetchGrievances();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredGrievances;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Complaints'),
        actions: [
          IconButton(
            onPressed: isLoading ? null : fetchGrievances,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText:
                    'Search by title, student ID or grievance ID',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
            ),

            const SizedBox(height: 14),

            buildStatusFilter(),

            const SizedBox(height: 18),

            Row(
              children: [
                const Text(
                  'All Complaints',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text('${items.length} found'),
              ],
            ),

            const SizedBox(height: 12),

            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : items.isEmpty
                      ? const Center(
                          child: Text('No grievances found'),
                        )
                      : RefreshIndicator(
                          onRefresh: fetchGrievances,
                          child: ListView.separated(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final grievance =
                                  Map<String, dynamic>.from(
                                items[index],
                              );

                              final status =
                                  grievance['status']?.toString() ??
                                      'Unknown';

                              return Card(
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.all(14),
                                  title: Text(
                                    grievance['title']?.toString() ??
                                        'Untitled',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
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
                                        Text(
                                          'ID: ${grievance['grievance_id'] ?? '-'}',
                                        ),
                                        Text(
                                          'Student: ${grievance['student_id'] ?? '-'}',
                                        ),
                                        Text(
                                          'Category: ${grievance['category'] ?? '-'}',
                                        ),
                                        const SizedBox(height: 6),
                                        Chip(
                                          label: Text(status),
                                          backgroundColor:
                                              getStatusColor(status)
                                                  .withValues(alpha: 0.12),
                                          labelStyle: TextStyle(
                                            color: getStatusColor(status),
                                          ),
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
            ),
          ],
        ),
      ),
    );
  }
}
