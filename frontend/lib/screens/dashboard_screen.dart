import 'package:flutter/material.dart';

import '../main.dart';
import '../services/api_service.dart';
import 'ai_assistant_screen.dart';
import 'submit_grievance_screen.dart';
import 'my_grievances_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String userId;
  final String fullName;
  final String email;
  final String studentId;
  final String role;

  const DashboardScreen({
    super.key,
    required this.userId,
    required this.fullName,
    required this.email,
    required this.studentId,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Student Grievance AI',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {},
            icon: const Icon(Icons.notifications_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(child: const Icon(Icons.person_outline)),
          ),
        ],
      ),

      // --------------------------------------------------
      // Drawer
      // --------------------------------------------------
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(fullName),
                accountEmail: Text(email),
                currentAccountPicture: const CircleAvatar(
                  child: Icon(Icons.person),
                ),
              ),

              ListTile(
                leading: const Icon(Icons.dashboard_outlined),
                title: const Text('Dashboard'),
                selected: true,
                onTap: () {
                  Navigator.pop(context);
                },
              ),

              ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: const Text('AI Assistant'),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AIAssistantScreen(),
                    ),
                  );
                },
              ),

              ListTile(
                leading: const Icon(Icons.edit_note_outlined),
                title: const Text('Submit Grievance'),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          SubmitGrievanceScreen(studentId: studentId),
                    ),
                  );
                },
              ),

              ListTile(
                leading: const Icon(Icons.history_outlined),
                title: const Text('My Grievances'),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MyGrievancesScreen(),
                    ),
                  );
                },
              ),

              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Rules & Policies'),
                onTap: () {},
              ),

              const Spacer(),

              const Divider(),

              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Profile'),
                onTap: () {},
              ),

              // --------------------------------------------------
              // Student Logout
              // --------------------------------------------------
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () async {
                  // Close the navigation drawer
                  Navigator.pop(context);

                  // Clear saved student authentication token
                  await ApiService.clearStudentToken();

                  if (!context.mounted) return;

                  // Remove all previous screens and open LoginScreen
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),

      // --------------------------------------------------
      // Dashboard Body
      // --------------------------------------------------
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                Text(
                  'Welcome back, $fullName! 👋',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'How can we help you today?',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),

                const SizedBox(height: 24),

                // AI Assistant Card
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Colors.indigo.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.smart_toy_outlined, size: 32),
                        ),

                        const SizedBox(width: 16),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AI Grievance Assistant',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Describe your problem and get '
                                'guidance based on official college policies.',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 12),

                        FilledButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AIAssistantScreen(),
                              ),
                            );
                          },
                          child: const Text('Ask AI'),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Quick Actions',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 14),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.5,
                  children: [
                    _ActionCard(
                      icon: Icons.edit_note_outlined,
                      title: 'Submit Grievance',
                      subtitle: 'Report a new issue',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                SubmitGrievanceScreen(studentId: studentId),
                          ),
                        );
                      },
                    ),

                    _ActionCard(
                      icon: Icons.history_outlined,
                      title: 'My Grievances',
                      subtitle: 'View complaint history',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyGrievancesScreen(),
                          ),
                        );
                      },
                    ),

                    _ActionCard(
                      icon: Icons.track_changes_outlined,
                      title: 'Track Complaint',
                      subtitle: 'Check current status',
                      onTap: () {},
                    ),

                    _ActionCard(
                      icon: Icons.menu_book_outlined,
                      title: 'Rules & Policies',
                      subtitle: 'Find official information',
                      onTap: () {},
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                const Text(
                  'Grievance Status',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _StatusCard(
                        title: 'Submitted',
                        count: '0',
                        icon: Icons.send_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatusCard(
                        title: 'In Progress',
                        count: '0',
                        icon: Icons.pending_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatusCard(
                        title: 'Resolved',
                        count: '0',
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text(
                      'Need help?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Use the AI Assistant to understand your grievance '
                      'and find the appropriate department.',
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AIAssistantScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// Action Card
// --------------------------------------------------

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 130;

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: compact ? 24 : 30),
                  SizedBox(height: compact ? 4 : 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// Status Card
// --------------------------------------------------

class _StatusCard extends StatelessWidget {
  final String title;
  final String count;
  final IconData icon;

  const _StatusCard({
    required this.title,
    required this.count,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 8),
            Text(
              count,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
