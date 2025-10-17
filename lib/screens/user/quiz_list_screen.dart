import 'package:cet140quiz/screens/admin/add_edit_quiz_screen.dart';
import 'package:cet140quiz/screens/user/take_quiz_screen.dart';
import 'package:cet140quiz/widgets/app_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class QuizListScreen extends StatelessWidget {
  final bool isAdmin;
  const QuizListScreen({super.key, required this.isAdmin});

  Future<void> _deleteQuiz(String docId) async {
    await FirebaseFirestore.instance.collection('quizzes').doc(docId).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CetAppBar(
        title: isAdmin ? 'Manage Quizzes' : 'Quizzes',
        // Show logout button only for regular users on this screen
        showLogoutButton: !isAdmin,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('quizzes').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No quizzes available.'));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var quiz = snapshot.data!.docs[index];
              var data = quiz.data() as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text(data['title'] ?? 'No Title'),
                  subtitle: Text(
                      '${data['questionCount'] ?? 0} questions • ${data['durationMinutes'] ?? 0} min'),
                  onTap: () {
                    if (isAdmin) {
                      // Admin navigates to edit screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddEditQuizScreen(quizDoc: quiz),
                        ),
                      );
                    } else {
                      // User navigates to take the quiz
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TakeQuizScreen(quizDoc: quiz),
                        ),
                      );
                    }
                  },
                  // Trailing buttons only for Admin
                  trailing: isAdmin
                      ? IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteQuiz(quiz.id),
                        )
                      : const Icon(Icons.arrow_forward_ios),
                ),
              );
            },
          );
        },
      ),
      // Floating Action Button only for Admin
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditQuizScreen(),
                  ),
                );
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}