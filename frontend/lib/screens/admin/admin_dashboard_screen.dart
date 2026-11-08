
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'admin_login_screen.dart';
import 'admin_complaints_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final String adminName;
  final String adminEmail;

  const AdminDashboardScreen({
    super.key,
    required this.adminName,
    required this.adminEmail,
  });

  @override
  State<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<Map<String, dynamic>> dashboardFuture;

  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    dashboardFuture = ApiService.getAdminDashboard();
  }

  // Refresh dashboard statistics
  void refreshDashboard() {
    setState(() {
      dashboardFuture = ApiService.getAdminDashboard();
    });
  }

  // Admin logout
  Future<void> logout() async {
    await ApiService.clearAdminToken();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminLoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 850;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F6FA),

          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            title: const Text(
              'Student Grievance AI',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF20243A),
              ),
            ),
            actions: [
              if (selectedIndex == 0)
                IconButton(
                  tooltip: 'Refresh dashboard',
                  onPressed: refreshDashboard,
                  icon: const Icon(Icons.refresh),
                ),

              if (isDesktop)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Text(
                      widget.adminName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

              IconButton(
                tooltip: 'Logout',
                onPressed: logout,
                icon: const Icon(Icons.logout),
              ),

              const SizedBox(width: 8),
            ],
          ),

          body: Row(
            children: [
              if (isDesktop) _buildSidebar(),

              Expanded(
                child: selectedIndex == 0
                    ? _buildDashboardContent()
                    : const AdminComplaintsScreen(),
              ),
            ],
          ),

          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() {
                      selectedIndex = index;
                    });
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.report_outlined),
                      selectedIcon: Icon(Icons.report),
                      label: 'Complaints',
                    ),
                  ],
                ),
        );
      },
    );
  }

  // Desktop sidebar
  Widget _buildSidebar() {
    return Container(
      width: 235,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'ADMIN PANEL',
              style: TextStyle(
                color: Colors.indigo,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),

          const SizedBox(height: 25),

          _sidebarItem(
            icon: Icons.dashboard_outlined,
            title: 'Dashboard',
            index: 0,
          ),

          _sidebarItem(
            icon: Icons.report_outlined,
            title: 'Complaints',
            index: 1,
          ),

          const Spacer(),

          const Divider(),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.adminName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  widget.adminEmail,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 12),

                TextButton.icon(
                  onPressed: logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Sidebar navigation item
  Widget _sidebarItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    final selected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      child: ListTile(
        selected: selected,
        selectedTileColor: Colors.indigo.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        leading: Icon(
          icon,
          color: selected ? Colors.indigo : Colors.grey.shade700,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.indigo : Colors.black87,
            fontWeight:
                selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () {
          setState(() {
            selectedIndex = index;
          });
        },
      ),
    );
  }

  // Dashboard content
  Widget _buildDashboardContent() {
    return FutureBuilder<Map<String, dynamic>>(
      future: dashboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Colors.red,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  FilledButton.icon(
                    onPressed: refreshDashboard,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data ?? {};

        final total = _number(data['total_grievances']);
        final submitted = _number(data['submitted']);
        final inProgress = _number(data['in_progress']);
        final resolved = _number(data['resolved']);
        final rejected = _number(data['rejected']);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Admin Dashboard',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF20243A),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Welcome back, ${widget.adminName}. '
                'Here is your grievance overview.',
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),

              const SizedBox(height: 28),

              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;

                  final columns = width >= 950
                      ? 4
                      : width >= 560
                          ? 2
                          : 1;

                  final cardWidth =
                      (width - (columns - 1) * 16) / columns;

                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _statCard(
                        width: cardWidth,
                        title: 'Total Complaints',
                        value: total,
                        icon: Icons.folder_open,
                        color: Colors.indigo,
                      ),

                      _statCard(
                        width: cardWidth,
                        title: 'Submitted',
                        value: submitted,
                        icon: Icons.send_outlined,
                        color: Colors.orange,
                      ),

                      _statCard(
                        width: cardWidth,
                        title: 'In Progress',
                        value: inProgress,
                        icon: Icons.pending_actions,
                        color: Colors.blue,
                      ),

                      _statCard(
                        width: cardWidth,
                        title: 'Resolved',
                        value: resolved,
                        icon: Icons.check_circle_outline,
                        color: Colors.green,
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),

              _statCard(
                width: double.infinity,
                title: 'Rejected Complaints',
                value: rejected,
                icon: Icons.cancel_outlined,
                color: Colors.red,
              ),

              const SizedBox(height: 28),

              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Complaint Management',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'View student complaints, review AI '
                        'recommendations and manage complaint status.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                        ),
                      ),

                      const SizedBox(height: 18),

                      FilledButton.icon(
                        onPressed: () {
                          setState(() {
                            selectedIndex = 1;
                          });
                        },
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Manage Complaints'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Signed in as ${widget.adminEmail}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Dashboard statistics card
  Widget _statCard({
    required double width,
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: width,
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 27,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value.toString(),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Convert API values safely to integers
  int _number(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
