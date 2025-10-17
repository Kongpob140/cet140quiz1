import 'package:cet140quiz/screens/admin/statistics_screen.dart';
import 'package:cet140quiz/screens/user/quiz_list_screen.dart';
import 'package:cet140quiz/widgets/app_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  // Helper function to create the new, stylish info cards
  Widget _buildInfoCard({
    required String title,
    required Stream<QuerySnapshot> stream,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 4,
      shadowColor: Colors.grey.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator();
                    return Text(
                      snapshot.data!.docs.length.toString(),
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333)),
                    );
                  },
                ),
                Text(
                  title,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper function to create menu items
  Widget _buildMenuItem({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: Colors.deepPurple),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
  
  // Helper for the welcome header
  Widget _buildAdminHeader() {
    final user = FirebaseAuth.instance.currentUser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome, Admin',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          user?.email ?? 'Loading admin details...',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const CetAppBar(title: 'Admin Dashboard'),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Header Section
          _buildAdminHeader(),
          const SizedBox(height: 24),

          // Overview Section Title
          const Text(
            'Overview',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
          ),
          const SizedBox(height: 16),

          // Info Cards Section
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  title: 'Users',
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  icon: Icons.group_outlined,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoCard(
                  title: 'Quizzes',
                  stream: FirebaseFirestore.instance.collection('quizzes').snapshots(),
                  icon: Icons.quiz_outlined,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Management Section Title
          const Text(
            'Management',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
          ),
          const SizedBox(height: 16),

          // Menu Section
          _buildMenuItem(
            context: context,
            title: 'Manage Quizzes',
            subtitle: 'Create, edit, and delete quizzes',
            icon: Icons.edit_document,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const QuizListScreen(isAdmin: true)),
            ),
          ),
          const SizedBox(height: 12),
          _buildMenuItem(
            context: context,
            title: 'View Statistics',
            subtitle: 'Check user scores and performance',
            icon: Icons.bar_chart_outlined,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const StatisticsScreen()),
            ),
          ),
          const SizedBox(height: 24),
          
          // Logout Section
          Card(
             elevation: 2,
             shadowColor: Colors.grey.withOpacity(0.1),
             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
             child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: () => FirebaseAuth.instance.signOut(),
             ),
          ),
        ],
      ),
    );
  }
}